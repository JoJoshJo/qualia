import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/playable.dart';

/// What the voice player is doing.
class VoiceStatus {
  const VoiceStatus({
    this.playing = false,
    this.loading = false,
    this.completed = false,
    this.position = Duration.zero,
    this.duration,
    this.speed = 1,
  });

  final bool playing;
  final bool loading;
  final bool completed;
  final Duration position;
  final Duration? duration;
  final double speed;

  VoiceStatus copyWith({bool? playing, Duration? position, bool? loading}) => VoiceStatus(
        playing: playing ?? this.playing,
        loading: loading ?? this.loading,
        completed: completed,
        position: position ?? this.position,
        duration: duration,
        speed: speed,
      );
}

/// The audio engine behind the app: one voice track plus looping ambient
/// sounds that can play under it. The real one is [QualiaAudioHandler]
/// (just_audio + audio_service); tests use a fake.
abstract interface class AudioBackend {
  Stream<VoiceStatus> get voiceStatus;

  /// Whether the ambient loops are playing (the lock screen can pause them).
  Stream<bool> get loopsPlaying;

  /// Everything was stopped from outside the app (notification Stop).
  Stream<void> get stopped;

  Future<void> loadVoice(Playable track, {Duration start = Duration.zero});
  Future<void> playVoice();
  Future<void> pauseVoice();
  Future<void> seekVoice(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> stopVoice();

  /// Add (or keep) a looping sound at [volume] (0–1).
  Future<void> addLoop(String id, String asset, double volume);
  Future<void> removeLoop(String id);
  Future<void> setLoopVolume(String id, double volume);
  Future<void> playLoops();
  Future<void> pauseLoops();

  /// What the lock screen shows when only sounds are playing.
  void describeMix(String? title, String? artAsset);

  /// Multiplies every volume (0–1); the sleep timer uses it to fade out.
  Future<void> setMasterVolume(double volume);

  /// Soft bell for breathing phase changes. Plays over everything else.
  Future<void> chime();
}

/// Overridden in main() with the audio_service handler.
final audioBackendProvider = Provider<AudioBackend>(
  (ref) => throw UnimplementedError('Override audioBackendProvider in main()'),
);
