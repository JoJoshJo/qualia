import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/player/data/playable.dart';
import 'package:qualia/features/player/data/resume_store.dart';
import 'package:qualia/features/player/data/sleep_timer.dart';
import 'package:qualia/features/player/state/mixer_controller.dart';
import 'package:qualia/features/player/state/player_controller.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:qualia/mock/mock_podcast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;
import 'support/fake_audio_backend.dart';

final episode = Playable.episode(mockEpisodes.first);
final otherEpisode = Playable.episode(mockEpisodes[1]);

class Harness {
  Harness(this.container, this.audio, this.prefs);

  final ProviderContainer container;
  final FakeAudioBackend audio;
  final SharedPreferences prefs;
  DateTime now = DateTime(2026, 12, 9, 22);

  PlayerController get player => container.read(playerProvider.notifier);
  MixerController get mixer => container.read(mixerProvider.notifier);
  SleepTimerController get timer => container.read(sleepTimerProvider.notifier);
}

Future<Harness> harness({FakeAudioBackend? audio, bool keepPrefs = false}) async {
  if (!keepPrefs) SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final backend = audio ?? FakeAudioBackend();
  late final Harness h;
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    audioBackendProvider.overrideWithValue(backend),
    clockProvider.overrideWithValue(() => h.now),
  ]);
  addTearDown(c.dispose);
  h = Harness(c, backend, prefs);
  // Start listening to the backend.
  c.read(playerProvider);
  c.read(mixerProvider);
  c.read(sleepTimerProvider);
  return h;
}

void main() {
  group('resume position', () {
    test('store: early positions and finished tracks are not kept', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ResumeStore(await SharedPreferences.getInstance());
      const ten = Duration(minutes: 10);

      await store.save('episode:a', const Duration(seconds: 3), duration: ten);
      expect(store.positionFor('episode:a'), isNull);

      await store.save('episode:a', const Duration(minutes: 4, seconds: 12), duration: ten);
      expect(store.positionFor('episode:a'), const Duration(minutes: 4, seconds: 12));

      // Within the last 15 s counts as finished: start over next time.
      await store.save('episode:a', const Duration(minutes: 9, seconds: 50), duration: ten);
      expect(store.positionFor('episode:a'), isNull);
    });

    test('player saves while playing and resumes there after a relaunch', () async {
      final h = await harness();
      await h.player.play(episode);
      expect(h.audio.loadedAt, Duration.zero);

      h.audio.emit(const VoiceStatus(
        playing: true,
        position: Duration(minutes: 2),
        duration: Duration(minutes: 10),
      ));
      expect(h.container.read(resumeStoreProvider).positionFor(episode.key), const Duration(minutes: 2));

      // "Relaunch": new container, same phone storage.
      final h2 = await harness(keepPrefs: true);
      await h2.player.play(episode);
      expect(h2.audio.loadedAt, const Duration(minutes: 2));
    });

    test('each track keeps its own position; pausing and switching save it', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.player.seekTo(const Duration(minutes: 3));
      await h.player.toggle(); // pause
      await h.player.play(otherEpisode);
      expect(h.audio.loadedAt, Duration.zero);
      await h.player.seekTo(const Duration(minutes: 1, seconds: 30));

      await h.player.play(episode);
      expect(h.audio.loadedAt, const Duration(minutes: 3));
      expect(h.player.resumePosition(otherEpisode), const Duration(minutes: 1, seconds: 30));
    });

    test('finishing a track clears its position', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.player.seekTo(const Duration(minutes: 5));
      expect(h.player.resumePosition(episode), const Duration(minutes: 5));
      h.audio.emit(const VoiceStatus(
        completed: true,
        position: Duration(minutes: 10),
        duration: Duration(minutes: 10),
      ));
      expect(h.player.resumePosition(episode), Duration.zero);
    });

    test('speed is for podcasts only', () async {
      final h = await harness();
      await h.player.play(Playable.audio(mockAudioPosts.first));
      await h.player.cycleSpeed();
      expect(h.container.read(playerProvider).status.speed, 1);

      await h.player.play(episode);
      await h.player.cycleSpeed();
      expect(h.container.read(playerProvider).status.speed, 1.25);
      await h.player.cycleSpeed();
      await h.player.cycleSpeed();
      expect(h.container.read(playerProvider).status.speed, 1);
    });
  });

  group('sleep timer', () {
    test('fade volume over the last 10 s', () {
      expect(SleepTimerState.fadeVolume(const Duration(minutes: 1)), 1);
      expect(SleepTimerState.fadeVolume(const Duration(seconds: 10)), 1);
      expect(SleepTimerState.fadeVolume(const Duration(seconds: 5)), 0.5);
      expect(SleepTimerState.fadeVolume(const Duration(seconds: 1)), closeTo(0.1, 1e-9));
      expect(SleepTimerState.fadeVolume(Duration.zero), 0);
    });

    test('15 min: full volume, fades in the last 10 s, then pauses everything', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.mixer.toggle('rain');
      h.timer.set(const SleepTimerChoice.minutes(15));
      final end = h.now.add(const Duration(minutes: 15));
      expect(h.timer.remaining(), const Duration(minutes: 15));

      h.now = end.subtract(const Duration(minutes: 1));
      h.timer.tick();
      expect(h.audio.master, 1);

      h.now = end.subtract(const Duration(seconds: 5));
      h.timer.tick();
      expect(h.audio.master, 0.5);

      h.now = end.add(const Duration(milliseconds: 100));
      h.timer.tick();
      await pumpEventQueue();
      expect(h.audio.status.playing, isFalse);
      expect(h.audio.loopsOn, isFalse);
      expect(h.container.read(mixerProvider).playing, isFalse);
      expect(h.container.read(sleepTimerProvider).active, isFalse);
      expect(h.audio.master, 1, reason: 'volume is restored for next time');
    });

    test('works for sounds alone (the mixer master timer)', () async {
      final h = await harness();
      await h.mixer.toggle('ocean');
      h.timer.set(const SleepTimerChoice.minutes(30));
      h.now = h.now.add(const Duration(minutes: 30, seconds: 1));
      h.timer.tick();
      await pumpEventQueue();
      expect(h.audio.loopsOn, isFalse);
    });

    test('end of track fades with the track and stops the sounds too', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.mixer.toggle('night');
      h.timer.set(const SleepTimerChoice.endOfTrack());

      h.audio.emit(const VoiceStatus(
        playing: true,
        position: Duration(minutes: 9, seconds: 55),
        duration: Duration(minutes: 10),
      ));
      h.timer.tick();
      expect(h.audio.master, 0.5);

      h.audio.emit(const VoiceStatus(
        completed: true,
        position: Duration(minutes: 10),
        duration: Duration(minutes: 10),
      ));
      await pumpEventQueue();
      expect(h.audio.loopsOn, isFalse);
      expect(h.container.read(sleepTimerProvider).active, isFalse);
      expect(h.audio.master, 1);
    });

    test('cancel turns it off and restores the volume', () async {
      final h = await harness();
      await h.mixer.toggle('rain');
      h.timer.set(const SleepTimerChoice.minutes(15));
      h.now = h.now.add(const Duration(minutes: 14, seconds: 58));
      h.timer.tick();
      expect(h.audio.master, lessThan(1));
      h.timer.cancel();
      expect(h.audio.master, 1);
      expect(h.audio.loopsOn, isTrue);
    });
  });

  group('mixer', () {
    test('up to 3 sounds; a 4th is refused until one is turned off', () async {
      final h = await harness();
      expect(await h.mixer.toggle('rain'), MixToggle.added);
      expect(await h.mixer.toggle('ocean'), MixToggle.added);
      expect(await h.mixer.toggle('fire'), MixToggle.added);
      expect(await h.mixer.toggle('wind'), MixToggle.full);
      expect(h.container.read(mixerProvider).sounds.map((s) => s.sound.id), ['rain', 'ocean', 'fire']);
      expect(h.audio.loops.keys, ['rain', 'ocean', 'fire']);

      expect(await h.mixer.toggle('ocean'), MixToggle.removed);
      expect(await h.mixer.toggle('wind'), MixToggle.added);
      expect(h.audio.loops.keys, ['rain', 'fire', 'wind']);
    });

    test('volume is kept between 0 and 1', () async {
      final h = await harness();
      await h.mixer.toggle('rain');
      expect(h.audio.loops['rain'], MixerController.defaultVolume);
      await h.mixer.setVolume('rain', 1.6);
      expect(h.container.read(mixerProvider).volumeOf('rain'), 1);
      await h.mixer.setVolume('rain', -0.2);
      expect(h.audio.loops['rain'], 0);
    });

    test('adding a sound starts the mix; it plays under a voice track', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.mixer.toggle('rain');
      expect(h.audio.loopsOn, isTrue);
      expect(h.audio.status.playing, isTrue);
    });

    test('solo plays just one sound', () async {
      final h = await harness();
      await h.mixer.toggle('rain');
      await h.mixer.toggle('ocean');
      await h.mixer.solo('night');
      expect(h.audio.loops.keys, ['night']);
      expect(h.audio.loopsOn, isTrue);
    });

    test('lock screen pause and stop stay in sync', () async {
      final h = await harness();
      await h.player.play(episode);
      await h.mixer.toggle('rain');
      h.audio.remotePauseLoops();
      expect(h.container.read(mixerProvider).playing, isFalse);
      h.audio.remoteStop();
      expect(h.container.read(mixerProvider).isEmpty, isTrue);
      expect(h.container.read(playerProvider).track, isNull);
    });
  });

  group('player UI', () {
    testWidgets('play from Home → full player → mini player → drag down to close', (t) async {
      final audio = FakeAudioBackend();
      await pumpSignedInApp(t, audio: audio);

      await t.tap(find.bySemanticsLabel(RegExp('^Play What is it like')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(audio.loaded, episode);
      expect(find.byTooltip('Close player'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);

      // Forward 15 s.
      await t.tap(find.byTooltip('Forward 15 seconds'));
      await t.pump();
      expect(audio.status.position, const Duration(seconds: 15));

      await t.tap(find.byTooltip('Close player'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final mini = find.bySemanticsLabel(RegExp('^Now playing: What is it like'));
      expect(mini, findsOneWidget);

      // Tap opens it again; drag down closes it.
      await t.tap(mini);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Close player'), findsOneWidget);
      await t.drag(find.text(episode.subtitle), const Offset(0, 400));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Close player'), findsNothing);
      expect(mini, findsOneWidget);
    });

    testWidgets('mixer page refuses a 4th sound with a message', (t) async {
      final audio = FakeAudioBackend();
      // Static row (reduce motion): the drifting one is covered in
      // carousel_test.dart.
      await pumpSignedInApp(t, audio: audio, reduceMotion: true);
      final c = ProviderScope.containerOf(t.element(find.byType(Navigator).first));
      c.read(routerProvider).go('/sounds');
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      for (final name in ['Rain', 'Ocean', 'Forest']) {
        await t.ensureVisible(find.bySemanticsLabel('$name sound'));
        await t.pump();
        await t.tap(find.bySemanticsLabel('$name sound'));
        await t.pump();
      }
      expect(audio.loops.length, 3);
      await t.ensureVisible(find.bySemanticsLabel('Night sound'));
      await t.tap(find.bySemanticsLabel('Night sound'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('up to 3 sounds'), findsOneWidget);
      expect(audio.loops.length, 3);
      expect(find.text('Your mix'), findsOneWidget);
    });
  });
}
