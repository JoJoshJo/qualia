import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/prefs.dart';
import '../../breathing/data/practice_log.dart';
import '../audio/audio_backend.dart';
import '../data/playable.dart';
import '../data/resume_store.dart';
import 'sleep_timer_controller.dart' show clockProvider;

final resumeStoreProvider = Provider((ref) => ResumeStore(ref.watch(sharedPreferencesProvider)));

class PlayerState {
  const PlayerState({this.track, this.status = const VoiceStatus()});

  /// Null when nothing is loaded (mini player hidden).
  final Playable? track;
  final VoiceStatus status;

  Duration? get duration => status.duration ?? track?.durationHint;

  double get progress {
    final d = duration;
    if (d == null || d.inMilliseconds == 0) return 0;
    return (status.position.inMilliseconds / d.inMilliseconds).clamp(0, 1).toDouble();
  }
}

/// Podcast speeds (Stan's audio always plays at 1x).
const playbackSpeeds = [1.0, 1.25, 1.5];

/// The voice player: episodes and Stan's audio. Saves the position of each
/// track on the phone and resumes from it.
class PlayerController extends Notifier<PlayerState> {
  /// Save at least this often while playing.
  static const saveEvery = Duration(seconds: 5);
  static const skip = Duration(seconds: 15);

  AudioBackend get _backend => ref.read(audioBackendProvider);
  ResumeStore get _resume => ref.read(resumeStoreProvider);
  Duration _lastSaved = Duration.zero;

  /// Stan's audio counts as practice once, when played to the end or 90%.
  bool _counted = false;
  static const countedAt = 0.9;

  @override
  PlayerState build() {
    final backend = ref.watch(audioBackendProvider);
    final subs = [
      backend.voiceStatus.listen(_onStatus),
      backend.stopped.listen((_) => state = const PlayerState()),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        s.cancel();
      }
    });
    return const PlayerState();
  }

  /// Where [track] would start: its saved position, or the beginning.
  Duration resumePosition(Playable track) => _resume.positionFor(track.key) ?? Duration.zero;

  /// Play [track], resuming where it was left. Same track: just keep playing.
  Future<void> play(Playable track) async {
    if (state.track == track) {
      if (!state.status.playing) await toggle();
      return;
    }
    await _saveNow();
    _counted = false;
    final start = resumePosition(track);
    _lastSaved = start;
    state = PlayerState(
      track: track,
      status: VoiceStatus(loading: true, position: start, duration: track.durationHint),
    );
    await _backend.loadVoice(track, start: start);
    await _backend.playVoice();
  }

  Future<void> toggle() async {
    if (state.track == null) return;
    if (state.status.playing) {
      await _backend.pauseVoice();
      await _saveNow();
    } else {
      if (state.status.completed) {
        _counted = false;
        await _backend.seekVoice(Duration.zero);
      }
      await _backend.playVoice();
    }
  }

  Future<void> seekTo(Duration position) async {
    final d = state.duration;
    var p = position < Duration.zero ? Duration.zero : position;
    if (d != null && p > d) p = d;
    state = PlayerState(track: state.track, status: state.status.copyWith(position: p));
    await _backend.seekVoice(p);
    await _saveNow();
  }

  Future<void> seekBy(Duration delta) => seekTo(state.status.position + delta);

  Future<void> setSpeed(double speed) async {
    if (state.track?.allowSpeed != true) return;
    await _backend.setSpeed(speed);
  }

  /// Next speed in [playbackSpeeds] (wraps around).
  Future<void> cycleSpeed() {
    final i = playbackSpeeds.indexOf(state.status.speed);
    return setSpeed(playbackSpeeds[(i + 1) % playbackSpeeds.length]);
  }

  /// Stop and hide the mini player (position is kept).
  Future<void> close() async {
    await _saveNow();
    state = const PlayerState();
    await _backend.stopVoice();
  }

  void _onStatus(VoiceStatus s) {
    final track = state.track;
    if (track == null) return;
    state = PlayerState(track: track, status: s);
    _maybeCount(track, s);
    if (s.completed) {
      _resume.clear(track.key);
      _lastSaved = Duration.zero;
    } else if (!s.loading && (s.position - _lastSaved).abs() >= saveEvery) {
      _saveNow();
    }
  }

  void _maybeCount(Playable track, VoiceStatus s) {
    if (_counted || track.kind != PlayableKind.audio || s.loading) return;
    final d = state.duration;
    final far = d != null && d > Duration.zero && s.position.inMilliseconds >= d.inMilliseconds * countedAt;
    if (!s.completed && !far) return;
    _counted = true;
    ref.read(practiceLogProvider).add(PracticeSession(
          type: PracticeSession.audio,
          pattern: track.id,
          seconds: (d ?? s.position).inSeconds,
          date: ref.read(clockProvider)(),
        ));
  }

  Future<void> _saveNow() async {
    final track = state.track;
    if (track == null || state.status.loading) return;
    _lastSaved = state.status.position;
    await _resume.save(track.key, state.status.position, duration: state.duration);
  }
}

final playerProvider = NotifierProvider<PlayerController, PlayerState>(PlayerController.new);
