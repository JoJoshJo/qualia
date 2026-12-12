import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../breathing/data/practice_log.dart';
import '../../journal/state/reflection_offer.dart';
import '../../meditate/data/meditate_catalog.dart';
import '../audio/audio_backend.dart';
import 'sleep_timer_controller.dart' show clockProvider;

class MixSound {
  const MixSound(this.sound, this.volume);

  final AmbientSound sound;

  /// 0–1.
  final double volume;
}

class MixerState {
  const MixerState({this.sounds = const [], this.playing = false});

  final List<MixSound> sounds;
  final bool playing;

  bool get isEmpty => sounds.isEmpty;
  bool get isFull => sounds.length >= MixerController.maxSounds;
  bool contains(String id) => sounds.any((s) => s.sound.id == id);
  double? volumeOf(String id) => sounds.where((s) => s.sound.id == id).firstOrNull?.volume;

  /// "Rain · Ocean".
  String get title => sounds.map((s) => s.sound.name).join(' · ');
}

enum MixToggle { added, removed, full }

/// Who stopped the mix. Only a stop by the user offers a reflection.
enum MixStop {
  /// Pause, remove the last sound or close it in the app.
  user,

  /// The sleep timer ran out.
  timer,

  /// The lock screen, headphones or the system (a call, another app).
  system,
}

/// Ambient sound mixer: up to three looping sounds with their own volume.
/// Plays under a voice track if one is playing.
class MixerController extends Notifier<MixerState> {
  static const maxSounds = 3;
  static const defaultVolume = 0.7;

  AudioBackend get _backend => ref.read(audioBackendProvider);

  /// When each sound started playing; saved as a practice session when it
  /// stops (for plan progress).
  final _since = <String, DateTime>{};

  /// The mix as a whole: when it started playing, and what was in it.
  /// When it stops after 5 minutes or more, a reflection is offered.
  DateTime? _spanStart;
  String _spanTitle = '';
  String? _spanSessionId;

  /// Set while a breathing session plays sound under itself: that's part
  /// of the breathing session, so no sound finish sheet.
  bool guided = false;

  /// Why the mix is about to stop; set just before the state changes.
  MixStop? _stopBy;

  @override
  set state(MixerState value) {
    super.state = value;
    _track(value);
  }

  void _track(MixerState s) {
    final now = ref.read(clockProvider)();
    final on = s.playing ? {for (final m in s.sounds) m.sound.id} : const <String>{};
    for (final id in [..._since.keys]) {
      if (on.contains(id)) continue;
      final played = now.difference(_since.remove(id)!);
      final session = PracticeSession(
        type: PracticeSession.sound,
        pattern: id,
        seconds: (played.inMilliseconds / 1000).round(),
        date: now,
      );
      _spanSessionId ??= session.id;
      ref.read(practiceLogProvider).add(session);
    }
    for (final id in on) {
      _since.putIfAbsent(id, () => now);
    }
    if (on.isNotEmpty) {
      _spanStart ??= now;
      _spanTitle = s.title;
    } else if (_spanStart != null) {
      final seconds = now.difference(_spanStart!).inSeconds;
      final id = _spanSessionId;
      if (!guided &&
          _stopBy == MixStop.user &&
          id != null &&
          ReflectionRules.offers(PracticeSession.sound, seconds)) {
        final m = (seconds / 60).round();
        ref.read(reflectionOfferProvider.notifier).offer(FinishedSession(
              sessionId: id,
              label: '$_spanTitle · ${Format.duration(seconds)}',
              title: '$m minutes of $_spanTitle',
            ));
      }
      _spanStart = null;
      _spanSessionId = null;
    }
    _stopBy = null;
  }

  @override
  MixerState build() {
    _since.clear();
    _spanStart = null;
    _spanSessionId = null;
    final backend = ref.watch(audioBackendProvider);
    final subs = [
      // The lock screen / headphones can pause and resume the mix.
      backend.loopsPlaying.listen((p) {
        if (p == state.playing) return;
        _stopBy = MixStop.system;
        state = MixerState(sounds: state.sounds, playing: p && !state.isEmpty);
      }),
      backend.stopped.listen((_) {
        _stopBy = MixStop.system;
        state = const MixerState();
      }),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        s.cancel();
      }
    });
    return const MixerState();
  }

  /// Turn a sound on or off. Turning one on starts the mix. A fourth sound
  /// is refused ([MixToggle.full]).
  Future<MixToggle> toggle(String id) async {
    if (state.contains(id)) {
      await remove(id);
      return MixToggle.removed;
    }
    if (state.isFull) return MixToggle.full;
    final sound = MeditateCatalog.sound(id);
    if (sound == null) return MixToggle.full;
    state = MixerState(sounds: [...state.sounds, MixSound(sound, defaultVolume)], playing: true);
    _describe();
    await _backend.addLoop(id, sound.audioAsset, defaultVolume);
    await _backend.playLoops();
    return MixToggle.added;
  }

  /// Play just this sound (from a sound's own page).
  Future<void> solo(String id) async {
    for (final s in [...state.sounds]) {
      if (s.sound.id != id) await remove(s.sound.id);
    }
    if (!state.contains(id)) {
      await toggle(id);
    } else {
      await play();
    }
  }

  Future<void> remove(String id) async {
    if (!state.contains(id)) return;
    final sounds = state.sounds.where((s) => s.sound.id != id).toList();
    _stopBy = MixStop.user;
    state = MixerState(sounds: sounds, playing: state.playing && sounds.isNotEmpty);
    _describe();
    await _backend.removeLoop(id);
  }

  Future<void> setVolume(String id, double volume) async {
    if (!state.contains(id)) return;
    final v = volume.clamp(0.0, 1.0);
    state = MixerState(
      sounds: [for (final s in state.sounds) s.sound.id == id ? MixSound(s.sound, v) : s],
      playing: state.playing,
    );
    await _backend.setLoopVolume(id, v);
  }

  Future<void> play() async {
    if (state.isEmpty) return;
    state = MixerState(sounds: state.sounds, playing: true);
    await _backend.playLoops();
  }

  /// Pause the mix. [by] says who: only the user's own stop (5 min or
  /// more) offers a reflection, never the sleep timer.
  Future<void> pause({MixStop by = MixStop.user}) async {
    _stopBy = by;
    state = MixerState(sounds: state.sounds, playing: false);
    await _backend.pauseLoops();
  }

  Future<void> togglePlay() => state.playing ? pause() : play();

  Future<void> clear() async {
    for (final s in [...state.sounds]) {
      await remove(s.sound.id);
    }
  }

  void _describe() => _backend.describeMix(
        state.isEmpty ? null : state.title,
        state.sounds.map((s) => s.sound.imageAsset).nonNulls.firstOrNull,
      );
}

final mixerProvider = NotifierProvider<MixerController, MixerState>(MixerController.new);
