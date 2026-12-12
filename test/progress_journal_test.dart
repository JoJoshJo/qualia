import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/breathing/data/practice_log.dart';
import 'package:qualia/features/journal/data/journal_models.dart';
import 'package:qualia/features/journal/state/journal_controller.dart';
import 'package:qualia/features/journal/state/reflection_offer.dart';
import 'package:qualia/features/journal/ui/journal_entry_page.dart';
import 'package:qualia/features/plan/data/plan_progress.dart';
import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/player/data/playable.dart';
import 'package:qualia/features/player/data/sleep_timer.dart';
import 'package:qualia/features/player/state/mixer_controller.dart';
import 'package:qualia/features/player/state/player_controller.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/features/progress/data/progress_stats.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:qualia/mock/mock_podcast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;
import 'support/fake_audio_backend.dart';

PracticeSession s(String type, DateTime end, int seconds, [String pattern = 'x']) =>
    PracticeSession(type: type, pattern: pattern, seconds: seconds, date: end);

/// A widget whose Semantics label is exactly [label] (built, maybe off screen).
Finder labelled(String label) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label);

const breathing = PracticeSession.breathing;
const sound = PracticeSession.sound;
const audio = PracticeSession.audio;
const episode = PracticeSession.episode;

void main() {
  group('progress maths', () {
    // Friday 11 Dec 2026; its week runs Mon 7 Dec 00:00 to Sun 13 Dec 23:59.
    final fri = DateTime(2026, 12, 11, 18);

    test('week is Monday to Sunday in local time', () {
      final w = ProgressStats.week(fri);
      expect(w.from, DateTime(2026, 12, 7));
      expect(w.to, DateTime(2026, 12, 14));
      final log = [
        s(breathing, DateTime(2026, 12, 6, 23, 59, 59), 60), // last Sunday night: not this week
        s(breathing, DateTime(2026, 12, 7, 0, 1), 60), // Monday just after midnight
        s(breathing, DateTime(2026, 12, 13, 23, 59), 60), // Sunday night
        s(breathing, DateTime(2026, 12, 14, 0, 0), 60), // next Monday
      ];
      expect(ProgressStats.thisWeek(log, fri).map((x) => x.date.day), [7, 13]);
      expect(ProgressStats.weekDays(log, fri), {0, 6});
      expect(ProgressStats.weekMinutes(log, fri), 2);
      // Same answer asked on the Monday morning and the Sunday night.
      expect(ProgressStats.weekDays(log, DateTime(2026, 12, 7, 0, 0)), {0, 6});
      expect(ProgressStats.weekDays(log, DateTime(2026, 12, 13, 23, 59, 59)), {0, 6});
      // A week across a month: Wed 2 Dec starts on Mon 30 Nov.
      expect(ProgressStats.week(DateTime(2026, 12, 2, 9)).from, DateTime(2026, 11, 30));
      // Sunday counts as the last day, not the first.
      expect(ProgressStats.week(DateTime(2026, 12, 13, 12)).from, DateTime(2026, 12, 7));
    });

    test('minutes: summed then rounded to the nearest minute once', () {
      expect(ProgressStats.minutes(29), 0);
      expect(ProgressStats.minutes(30), 1);
      expect(ProgressStats.minutes(89), 1);
      expect(ProgressStats.minutes(90), 2);
      // Three 50 s sessions = 150 s = 3 min (not 1 + 1 + 1).
      final day = DateTime(2026, 12, 9);
      final log = [
        for (final h in [8, 12, 20]) s(breathing, DateTime(2026, 12, 9, h), 50),
      ];
      expect(ProgressStats.minutesOn(log, day), 3);
    });

    test('overlaps count once: a mix of sounds, rain under breathing', () {
      final end = DateTime(2026, 12, 10, 21);
      final mix = [s(sound, end, 600, 'rain'), s(sound, end, 600, 'ocean'), s(sound, end, 300, 'fire')];
      expect(ProgressStats.minutesIn(mix), 10);
      expect(ProgressStats.counts(mix).sounds, 1, reason: 'one mix = one session');

      final morning = DateTime(2026, 12, 10, 7, 5);
      final guided = [s(breathing, morning, 300, 'box'), s(sound, morning, 302, 'rain')];
      expect(ProgressStats.minutesIn(guided), 5);
      final c = ProgressStats.counts(guided);
      expect((c.breathing, c.sounds, c.audio), (1, 0, 0), reason: 'rain was part of breathing');

      final all = [...mix, ...guided, s(audio, DateTime(2026, 12, 10, 13), 600, 'a1')];
      expect(ProgressStats.counts(all).total, 3);
      expect(ProgressStats.minutesIn(all), 25);
    });

    test('episodes: listening, not practice; each counts once', () {
      final d = DateTime(2026, 12, 10, 9);
      final log = [
        s(episode, d, 3600, 'e1'),
        s(episode, d.add(const Duration(days: 1)), 3600, 'e1'), // listened again
        s(episode, d, 2400, 'e2'),
      ];
      expect(ProgressStats.episodesFinished(log), 2);
      expect(ProgressStats.minutesIn(log), 0);
      expect(ProgressStats.counts(log).total, 0);
      expect(ProgressStats.weekDays(log, fri), isEmpty);
      expect(PlanProgress.practicedOn(d, log), isFalse, reason: 'not a plan practice day');
    });

    test('last 4 weeks: 28 days, oldest first, today last', () {
      final log = [s(breathing, DateTime(2026, 12, 11, 8), 120), s(breathing, DateTime(2026, 11, 14, 8), 60)];
      final days = ProgressStats.daily(log, fri);
      expect(days, hasLength(28));
      expect(days.first.day, DateTime(2026, 11, 14));
      expect(days.first.minutes, 1);
      expect(days.last.day, DateTime(2026, 12, 11));
      expect(days.last.minutes, 2);
    });

    test('gentle copy', () {
      expect(ProgressStats.weekLine(4), '4 days this week. Nice rhythm.');
      for (var d = 0; d <= 7; d++) {
        expect(ProgressStats.weekLine(d), isNot(matches(RegExp('miss|streak|only', caseSensitive: false))));
      }
    });

    group('90% rule (player)', () {
      late ProviderContainer c;
      late FakeAudioBackend backend;
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        backend = FakeAudioBackend();
        c = ProviderContainer(overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioBackendProvider.overrideWithValue(backend),
          clockProvider.overrideWithValue(() => fri),
        ]);
        addTearDown(c.dispose);
      });

      VoiceStatus at(int min, {int of = 40, bool completed = false}) => VoiceStatus(
          playing: !completed,
          completed: completed,
          position: Duration(minutes: min),
          duration: Duration(minutes: of));

      test('an episode counts as listened at 90%, once', () async {
        final e = mockEpisodes.first;
        await c.read(playerProvider.notifier).play(Playable.episode(e));
        backend.emit(at(35)); // 87.5%
        await Future<void>.delayed(Duration.zero);
        expect(c.read(practiceSessionsProvider), isEmpty);
        backend.emit(at(36)); // 90%
        backend.emit(at(40, completed: true));
        await Future<void>.delayed(Duration.zero);
        final log = c.read(practiceSessionsProvider);
        expect([for (final x in log) (x.type, x.pattern)], [(episode, e.id)]);
        expect(ProgressStats.episodesFinished(log), 1);
        expect(c.read(reflectionOfferProvider), isNull, reason: 'no reflection after a podcast');
      });
    });
  });

  group('finish-screen prompt only after qualifying sessions', () {
    test('rules', () {
      expect(ReflectionRules.offers(breathing, 30), isTrue);
      expect(ReflectionRules.offers(breathing, 29), isFalse, reason: 'not saved, not finished');
      expect(ReflectionRules.offers(sound, 300), isTrue);
      expect(ReflectionRules.offers(sound, 299), isFalse);
      expect(ReflectionRules.offers(audio, 600), isFalse, reason: 'only when played to the end');
      expect(ReflectionRules.offers(audio, 600, completed: true), isTrue);
      expect(ReflectionRules.offers(episode, 3600, completed: true), isFalse);
    });

    late ProviderContainer c;
    late FakeAudioBackend backend;
    late DateTime now;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      backend = FakeAudioBackend();
      now = DateTime(2026, 12, 11, 21);
      c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioBackendProvider.overrideWithValue(backend),
        clockProvider.overrideWithValue(() => now),
      ]);
      addTearDown(c.dispose);
    });

    test('sounds: offered when a mix of 5 min or more stops; not for shorter', () async {
      final mixer = c.read(mixerProvider.notifier);
      await mixer.solo('rain');
      now = now.add(const Duration(minutes: 4, seconds: 59));
      await mixer.pause();
      expect(c.read(reflectionOfferProvider), isNull);

      await mixer.play();
      await mixer.toggle('ocean');
      now = now.add(const Duration(minutes: 12));
      await mixer.pause();
      final offer = c.read(reflectionOfferProvider)!;
      expect(offer.title, '12 minutes of Rain · Ocean');
      final log = c.read(practiceSessionsProvider);
      expect(log.map((x) => x.id), contains(offer.sessionId), reason: 'linked to a logged session');
    });

    test('sleep timer stopping the mix: no sheet, but the time still counts', () async {
      final mixer = c.read(mixerProvider.notifier);
      final timer = c.read(sleepTimerProvider.notifier);
      await mixer.solo('rain');
      timer.set(const SleepTimerChoice.minutes(30));
      now = now.add(const Duration(minutes: 30));
      timer.tick();
      await Future<void>.delayed(Duration.zero);
      expect(c.read(mixerProvider).playing, isFalse);
      expect(c.read(reflectionOfferProvider), isNull);
      final log = c.read(practiceSessionsProvider);
      expect([for (final x in log) (x.type, x.pattern, x.seconds)], [(sound, 'rain', 1800)]);

      // The next stop by the user is offered as usual.
      await mixer.play();
      now = now.add(const Duration(minutes: 6));
      await mixer.pause();
      expect(c.read(reflectionOfferProvider)?.title, '6 minutes of Rain');
    });

    test('lock screen or headphones pause, or the system stops it: no sheet', () async {
      final mixer = c.read(mixerProvider.notifier);
      await mixer.solo('rain');
      now = now.add(const Duration(minutes: 20));
      backend.remotePauseLoops();
      expect(c.read(mixerProvider).playing, isFalse);
      expect(c.read(reflectionOfferProvider), isNull);

      await mixer.play();
      now = now.add(const Duration(minutes: 20));
      backend.remoteStop();
      expect(c.read(mixerProvider).isEmpty, isTrue);
      expect(c.read(reflectionOfferProvider), isNull);
    });

    test('user stops: pause, removing the last sound, or closing the mix', () async {
      final mixer = c.read(mixerProvider.notifier);
      for (final stop in <Future<void> Function()>[
        mixer.togglePlay,
        () => mixer.toggle('rain').then((_) {}),
        mixer.clear,
      ]) {
        c.read(reflectionOfferProvider.notifier).clear();
        if (c.read(mixerProvider).isEmpty) {
          await mixer.solo('rain');
        } else {
          await mixer.play();
        }
        now = now.add(const Duration(minutes: 5));
        await stop();
        expect(c.read(reflectionOfferProvider)?.title, '5 minutes of Rain');
      }
    });

    test('sounds under a breathing session are not offered', () async {
      final mixer = c.read(mixerProvider.notifier)..guided = true;
      await mixer.solo('rain');
      now = now.add(const Duration(minutes: 10));
      await mixer.pause();
      expect(c.read(reflectionOfferProvider), isNull);
    });

    test('Stan\'s audio: offered when played to the end, not at 90%', () async {
      final post = mockAudioPosts.first;
      await c.read(playerProvider.notifier).play(Playable.audio(post));
      backend.emit(const VoiceStatus(playing: true, position: Duration(minutes: 9), duration: Duration(minutes: 10)));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(reflectionOfferProvider), isNull);
      backend.emit(const VoiceStatus(completed: true, position: Duration(minutes: 10), duration: Duration(minutes: 10)));
      await Future<void>.delayed(Duration.zero);
      final offer = c.read(reflectionOfferProvider)!;
      expect(offer.sessionId, c.read(practiceSessionsProvider).single.id);
      expect(offer.title, 'You listened to ${post.title}');
    });
  });

  group('journal', () {
    late SharedPreferences prefs;
    late DateTime now;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      now = DateTime(2026, 12, 11, 9);
    });
    ProviderContainer container() {
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => now),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('save, edit, delete, newest first, kept on the phone', () async {
      final c = container();
      final j = c.read(journalProvider.notifier);
      final first = j.draft(prompt: 'What did you notice?', sessionId: 'breathing:box:1', sessionLabel: 'Box · 5 min');
      await j.save(first);
      expect(c.read(journalProvider), isEmpty, reason: 'blank entries are not kept');
      await j.save(first.copyWith(body: 'My shoulders dropped.', mood: Mood.calm));
      now = now.add(const Duration(hours: 3));
      final second = j.draft();
      await j.save(second.copyWith(mood: Mood.tired));
      expect(c.read(journalProvider).map((e) => e.id), [second.id, first.id]);

      now = now.add(const Duration(hours: 1));
      await j.save(j.byId(first.id)!.copyWith(body: 'My shoulders dropped.\nAnd my jaw.'));
      final again = container().read(journalProvider);
      final e = again.firstWhere((x) => x.id == first.id);
      expect(e.body, 'My shoulders dropped.\nAnd my jaw.');
      expect(e.firstLine, 'My shoulders dropped.');
      expect(e.mood, Mood.calm);
      expect(e.prompt, 'What did you notice?');
      expect(e.sessionId, 'breathing:box:1');
      expect(e.updatedAt, now);
      expect(e.createdAt, DateTime(2026, 12, 11, 9), reason: 'still sorted by when it was written');

      // Clearing an entry removes it; delete removes it.
      await j.save(e.copyWith(body: '  ', clearMood: true));
      expect(c.read(journalProvider).map((x) => x.id), [second.id]);
      await j.delete(second.id);
      expect(container().read(journalProvider), isEmpty);
    });

    test('search: text, prompt, mood; any case', () {
      JournalEntry e(String id, String body, {Mood? mood, String? prompt}) => JournalEntry(
          id: id, createdAt: now, updatedAt: now, body: body, mood: mood, prompt: prompt);
      final all = [
        e('a', 'Walked by the sea'),
        e('b', 'Long day', mood: Mood.tired),
        e('c', 'My sister', prompt: 'One thing you\'re grateful for'),
      ];
      List<String> find(String q) => JournalController.search(all, q).map((x) => x.id).toList();
      expect(find(''), ['a', 'b', 'c']);
      expect(find('SEA'), ['a']);
      expect(find('tired'), ['b']);
      expect(find('grateful'), ['c']);
      expect(find('mountain'), isEmpty);
    });

    test('prompts rotate', () {
      final j = container().read(journalProvider.notifier);
      expect([for (var i = 0; i < 3; i++) j.nextPrompt()],
          ['What did you notice?', 'What are you carrying today?', 'One thing you\'re grateful for']);
      expect(container().read(journalProvider.notifier).nextPrompt(), reflectionPrompts[3], reason: 'saved');
    });

    test('delete all', () async {
      final c = container();
      final j = c.read(journalProvider.notifier);
      await j.save(j.draft().copyWith(body: 'one'));
      now = now.add(const Duration(minutes: 1));
      await j.save(j.draft().copyWith(body: 'two'));
      await j.deleteAll();
      expect(container().read(journalProvider), isEmpty);
    });
  });

  group('screens', () {
    final now = DateTime(2026, 12, 11, 9);
    Future<ProviderContainer> app(WidgetTester t) async {
      await pumpSignedInApp(t, overrides: [clockProvider.overrideWithValue(() => now)]);
      return ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    }

    Future<void> settle(WidgetTester t) async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }

    testWidgets('journal: empty state, write (autosaves), search, edit, delete', (t) async {
      final c = await app(t);
      c.read(routerProvider).push('/journal');
      await settle(t);
      expect(find.text('Your thoughts live here.\nOnly you can see them.'), findsOneWidget);

      await t.tap(find.text('New entry'));
      await settle(t);
      await t.tap(find.text('Grateful'));
      await t.enterText(find.byKey(const ValueKey('journal-text')), 'Coffee with Sam\nand a slow walk');
      await t.pump(JournalEntryPage.autosaveDelay);
      await t.pump();
      expect(c.read(journalProvider).single.body, 'Coffee with Sam\nand a slow walk', reason: 'saved while typing');
      expect(find.text('Saved'), findsOneWidget);

      await t.tap(find.byTooltip('Back'));
      await settle(t);
      expect(find.text('Coffee with Sam'), findsOneWidget);
      expect(find.text('Grateful'), findsOneWidget);

      await t.enterText(find.byType(TextField), 'walk');
      await t.pump();
      expect(find.text('Coffee with Sam'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'mountains');
      await t.pump();
      expect(find.text('Nothing matches "mountains".'), findsOneWidget);
      await t.enterText(find.byType(TextField), '');
      await t.pump();

      await t.tap(find.text('Coffee with Sam'));
      await settle(t);
      await t.enterText(find.byKey(const ValueKey('journal-text')), 'Tea with Sam');
      await t.tap(find.byTooltip('Back')); // leaving saves straight away
      await settle(t);
      expect(c.read(journalProvider).single.body, 'Tea with Sam');

      await t.tap(find.text('Tea with Sam'));
      await settle(t);
      await t.tap(find.text('Delete entry'));
      await settle(t);
      await t.tap(find.text('Delete'));
      await settle(t);
      expect(c.read(journalProvider), isEmpty);
      expect(find.text('Your thoughts live here.\nOnly you can see them.'), findsOneWidget);
    });

    testWidgets('finish sheet offers a reflection, linked to the session; "Not now" too', (t) async {
      final c = await app(t);
      final offers = c.read(reflectionOfferProvider.notifier);
      offers.offer(const FinishedSession(sessionId: 'sound:rain:1', label: 'Rain · 12 min', title: '12 minutes of Rain'));
      await settle(t);
      expect(find.text('12 minutes of Rain'), findsOneWidget);
      await t.tap(find.text('Not now'));
      await settle(t);
      expect(find.text('12 minutes of Rain'), findsNothing);
      expect(c.read(journalProvider), isEmpty, reason: 'never forced');

      offers.offer(const FinishedSession(sessionId: 'sound:rain:2', label: 'Rain · 12 min', title: '12 minutes of Rain'));
      await settle(t);
      await t.tap(find.text('Write a reflection'));
      await settle(t);
      expect(find.text('What did you notice?'), findsOneWidget);
      expect(find.text('After Rain · 12 min'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('journal-text')), 'Slept quickly');
      await t.pump(JournalEntryPage.autosaveDelay);
      await t.pump();
      final e = c.read(journalProvider).single;
      expect((e.sessionId, e.prompt), ('sound:rain:2', 'What did you notice?'));
    });

    testWidgets('profile shows real numbers; delete all asks twice', (t) async {
      final c = await app(t);
      await t.runAsync(() async {
        final log = c.read(practiceLogProvider);
        await log.add(s(breathing, DateTime(2026, 12, 8, 8), 300, 'box'));
        await log.add(s(breathing, DateTime(2026, 12, 10, 8), 330, 'box'));
        await log.add(s(episode, DateTime(2026, 12, 9, 8), 3000, mockEpisodes.first.id));
        final j = c.read(journalProvider.notifier);
        await j.save(j.draft().copyWith(body: 'Private thought'));
      });
      c.read(routerProvider).go('/profile');
      await settle(t);
      expect(labelled('11 min this week'), findsOneWidget);
      expect(labelled('2 days this week'), findsOneWidget);
      expect(labelled('2 sessions'), findsOneWidget);
      expect(labelled('1 episodes'), findsOneWidget);
      expect(find.text('Private thought'), findsNothing, reason: 'journal text only in the Journal');

      await t.scrollUntilVisible(find.text('Delete all my journal entries'), 200,
          scrollable: find.byType(Scrollable).first);
      Scrollable.ensureVisible(t.element(find.text('Delete all my journal entries')), alignment: 0.4);
      await settle(t);
      await t.tap(find.text('Delete all my journal entries'));
      await settle(t);
      expect(find.text('This deletes 1 entry from this phone.'), findsOneWidget);
      await t.tap(find.text('Continue'));
      await settle(t);
      expect(c.read(journalProvider), hasLength(1), reason: 'not yet');
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(c.read(journalProvider), hasLength(1));

      await t.tap(find.text('Delete all my journal entries'));
      await settle(t);
      await t.tap(find.text('Continue'));
      await settle(t);
      await t.tap(find.text('Delete all'));
      await settle(t);
      expect(c.read(journalProvider), isEmpty);
    });

    testWidgets('progress page: week, dots, types, all time', (t) async {
      final c = await app(t);
      await t.runAsync(() async {
        final log = c.read(practiceLogProvider);
        await log.add(s(breathing, DateTime(2026, 12, 7, 8), 300, 'box')); // Mon
        await log.add(s(sound, DateTime(2026, 12, 9, 22), 900, 'rain')); // Wed
        await log.add(s(audio, DateTime(2026, 12, 11, 7), 600, mockAudioPosts.first.id)); // Fri
        await log.add(s(breathing, DateTime(2026, 11, 30, 8), 120, 'box')); // last week
      });
      c.read(routerProvider).push('/progress');
      await settle(t);
      expect(find.text('30'), findsOneWidget, reason: 'minutes this week');
      expect(find.text('3 days this week. Nice rhythm.'), findsOneWidget);
      for (final (i, on) in [(0, true), (1, false), (2, true), (4, true), (6, false)]) {
        expect(find.byKey(ValueKey('day-$i-${on ? 'on' : 'off'}')), findsOneWidget);
      }
      expect(labelled('1 Breathing'), findsOneWidget);
      expect(labelled('1 Sounds'), findsOneWidget);
      expect(labelled('1 Stan\'s audio'), findsOneWidget);
      expect(labelled('32 Minutes'), findsOneWidget);
      expect(labelled('4 Sessions'), findsOneWidget);
    });
  });
}
