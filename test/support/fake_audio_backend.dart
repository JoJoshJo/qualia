import 'dart:async';

import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/player/data/playable.dart';

/// In-memory [AudioBackend]: records calls, lets tests drive the status.
class FakeAudioBackend implements AudioBackend {
  final _voice = StreamController<VoiceStatus>.broadcast(sync: true);
  final _loopsPlaying = StreamController<bool>.broadcast(sync: true);
  final _stopped = StreamController<void>.broadcast(sync: true);

  Playable? loaded;
  Duration loadedAt = Duration.zero;
  VoiceStatus status = const VoiceStatus();
  final loops = <String, double>{};
  bool loopsOn = false;
  double master = 1;
  final masterHistory = <double>[];

  /// Push a status as the real player would.
  void emit(VoiceStatus s) {
    status = s;
    _voice.add(s);
  }

  @override
  Stream<VoiceStatus> get voiceStatus => _voice.stream;
  @override
  Stream<bool> get loopsPlaying => _loopsPlaying.stream;
  @override
  Stream<void> get stopped => _stopped.stream;

  @override
  Future<void> loadVoice(Playable track, {Duration start = Duration.zero}) async {
    loaded = track;
    loadedAt = start;
    emit(VoiceStatus(position: start, duration: const Duration(minutes: 10)));
  }

  @override
  Future<void> playVoice() async => emit(VoiceStatus(
        playing: true,
        position: status.position,
        duration: status.duration,
        speed: status.speed,
      ));

  @override
  Future<void> pauseVoice() async => emit(VoiceStatus(
        position: status.position,
        duration: status.duration,
        speed: status.speed,
      ));

  @override
  Future<void> seekVoice(Duration position) async => emit(VoiceStatus(
        playing: status.playing,
        position: position,
        duration: status.duration,
        speed: status.speed,
      ));

  @override
  Future<void> setSpeed(double speed) async => emit(VoiceStatus(
        playing: status.playing,
        position: status.position,
        duration: status.duration,
        speed: speed,
      ));

  @override
  Future<void> stopVoice() async {
    loaded = null;
    status = const VoiceStatus();
  }

  @override
  Future<void> addLoop(String id, String asset, double volume) async => loops[id] = volume;
  @override
  Future<void> removeLoop(String id) async {
    loops.remove(id);
    if (loops.isEmpty) loopsOn = false;
  }

  @override
  Future<void> setLoopVolume(String id, double volume) async {
    if (loops.containsKey(id)) loops[id] = volume;
  }

  @override
  Future<void> playLoops() async => loopsOn = loops.isNotEmpty;
  @override
  Future<void> pauseLoops() async => loopsOn = false;
  @override
  void describeMix(String? title, String? artAsset) {}

  int chimes = 0;

  @override
  Future<void> chime() async => chimes++;

  @override
  Future<void> setMasterVolume(double volume) async {
    master = volume;
    masterHistory.add(volume);
  }

  /// Simulate the lock screen pausing / stopping.
  void remotePauseLoops() {
    loopsOn = false;
    _loopsPlaying.add(false);
  }

  void remoteStop() {
    loaded = null;
    loops.clear();
    loopsOn = false;
    _stopped.add(null);
  }
}
