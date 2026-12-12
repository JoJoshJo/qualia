import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/media.dart';
import '../data/playable.dart';
import 'audio_backend.dart';

/// The one shared player: a voice track (episodes, Stan's audio) plus up to
/// three looping ambient sounds, published to the lock screen, notification,
/// headphones and Bluetooth through audio_service.
class QualiaAudioHandler extends BaseAudioHandler with SeekHandler implements AudioBackend {
  QualiaAudioHandler._();

  static const skipInterval = Duration(seconds: 15);

  /// Starts the background service. Call once from main().
  static Future<QualiaAudioHandler> start() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    final handler = await AudioService.init(
      builder: QualiaAudioHandler._,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.qualiaexperience.app.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationIcon: 'mipmap/ic_launcher',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        fastForwardInterval: skipInterval,
        rewindInterval: skipInterval,
      ),
    );
    handler._init(session);
    return handler;
  }

  final _voice = AudioPlayer();
  AudioPlayer? _chime;
  final _loops = <String, _Loop>{};
  final _voiceStatus = StreamController<VoiceStatus>.broadcast();
  final _loopsPlayingCtrl = StreamController<bool>.broadcast();
  final _stopped = StreamController<void>.broadcast();
  Playable? _track;
  MediaItem? _mixItem;
  bool _loopsPlaying = false;
  double _master = 1;

  // What a lock-screen / headset pause stopped, so play brings back the same.
  bool _resumeVoice = false;
  bool _resumeLoops = false;

  void _init(AudioSession session) {
    // Headphones unplugged / Bluetooth dropped: pause everything.
    session.becomingNoisyEventStream.listen((_) => pause());
    _voice.playerStateStream.listen((_) => _publish());
    _voice.positionStream.listen((_) => _publish());
    _voice.durationStream.listen((d) {
      final item = mediaItem.value;
      if (item != null && item.id == _track?.key && d != null) mediaItem.add(item.copyWith(duration: d));
      _publish();
    });
    _voice.speedStream.listen((_) => _publish());
  }

  // ---- AudioBackend (app side) ----

  @override
  Stream<VoiceStatus> get voiceStatus => _voiceStatus.stream;

  @override
  Stream<bool> get loopsPlaying => _loopsPlayingCtrl.stream;

  @override
  Stream<void> get stopped => _stopped.stream;

  @override
  Future<void> loadVoice(Playable track, {Duration start = Duration.zero}) async {
    _track = track;
    mediaItem.add(MediaItem(
      id: track.key,
      title: track.title,
      album: track.kind == PlayableKind.episode ? 'The Qualia Experience' : 'Qualia',
      artist: track.subtitle,
      duration: track.durationHint,
      artUri: await _artUri(track.artAsset),
    ));
    await _voice.setSpeed(1);
    if (isAssetPath(track.audioAsset)) {
      await _voice.setAsset(track.audioAsset, initialPosition: start);
    } else {
      await _voice.setFilePath(track.audioAsset, initialPosition: start);
    }
    await _voice.setVolume(_master);
    _publish();
  }

  @override
  Future<void> playVoice() async {
    unawaited(_voice.play());
  }

  @override
  Future<void> pauseVoice() => _voice.pause();

  @override
  Future<void> seekVoice(Duration position) => _voice.seek(position);

  @override
  Future<void> setSpeed(double speed) => _voice.setSpeed(speed);

  @override
  Future<void> stopVoice() async {
    _track = null;
    await _voice.stop();
    mediaItem.add(_loops.isEmpty ? null : _mixItem);
    _publish();
  }

  @override
  Future<void> addLoop(String id, String asset, double volume) async {
    if (_loops.containsKey(id)) return setLoopVolume(id, volume);
    final player = AudioPlayer();
    final loop = _Loop(player, volume);
    _loops[id] = loop;
    await player.setAsset(asset);
    // LoopMode.one loops the asset without a gap.
    await player.setLoopMode(LoopMode.one);
    await player.setVolume(volume * _master);
    if (_loopsPlaying) unawaited(player.play());
  }

  @override
  Future<void> removeLoop(String id) async {
    final loop = _loops.remove(id);
    await loop?.player.dispose();
    if (_loops.isEmpty) {
      _setLoopsPlaying(false);
      if (_track == null) mediaItem.add(null);
    }
    _publish();
  }

  @override
  Future<void> setLoopVolume(String id, double volume) async {
    final loop = _loops[id];
    if (loop == null) return;
    loop.volume = volume;
    await loop.player.setVolume(volume * _master);
  }

  @override
  Future<void> playLoops() async {
    if (_loops.isEmpty) return;
    for (final l in _loops.values) {
      unawaited(l.player.play());
    }
    _setLoopsPlaying(true);
    if (_track == null && _mixItem != null) mediaItem.add(_mixItem);
    _publish();
  }

  @override
  Future<void> pauseLoops() async {
    for (final l in _loops.values) {
      await l.player.pause();
    }
    _setLoopsPlaying(false);
    _publish();
  }

  @override
  void describeMix(String? title, String? artAsset) {
    if (title == null) {
      _mixItem = null;
      return;
    }
    unawaited(_artUri(artAsset).then((art) {
      _mixItem = MediaItem(id: 'mix', title: title, album: 'Qualia', artist: 'Sounds', artUri: art);
      if (_track == null && _loops.isNotEmpty) mediaItem.add(_mixItem);
    }));
  }

  @override
  Future<void> setMasterVolume(double volume) async {
    _master = volume;
    await _voice.setVolume(volume);
    for (final l in _loops.values) {
      await l.player.setVolume(l.volume * volume);
    }
  }

  @override
  Future<void> chime() async {
    try {
      var c = _chime;
      if (c == null) {
        c = _chime = AudioPlayer();
        await c.setAsset(chimeAsset);
        await c.setVolume(0.6);
      }
      await c.seek(Duration.zero);
      unawaited(c.play());
    } on Object {
      // A missed chime shouldn't interrupt a session.
    }
  }

  static const chimeAsset = 'assets/audio/ui/chime.m4a';

  // ---- audio_service (lock screen, notification, headset, Bluetooth) ----

  @override
  Future<void> play() async {
    var voice = _resumeVoice;
    var loops = _resumeLoops;
    if (!voice && !loops) {
      voice = _track != null;
      loops = !voice;
    }
    _resumeVoice = _resumeLoops = false;
    if (voice && _track != null) await playVoice();
    if (loops) await playLoops();
  }

  @override
  Future<void> pause() async {
    _resumeVoice = _voice.playing;
    _resumeLoops = _loopsPlaying;
    await _voice.pause();
    await pauseLoops();
  }

  @override
  Future<void> stop() async {
    await _voice.stop();
    _track = null;
    for (final id in _loops.keys.toList()) {
      await removeLoop(id);
    }
    mediaItem.add(null);
    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.idle,
      playing: false,
    ));
    _stopped.add(null);
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _voice.seek(position);

  // Bluetooth / car next & previous skip ±15 s inside the track.
  @override
  Future<void> skipToNext() => fastForward();

  @override
  Future<void> skipToPrevious() => rewind();

  void _setLoopsPlaying(bool v) {
    if (_loopsPlaying == v) return;
    _loopsPlaying = v;
    _loopsPlayingCtrl.add(v);
  }

  void _publish() {
    final hasVoice = _track != null;
    final ps = _voice.processingState;
    final completed = hasVoice && ps == ProcessingState.completed;
    _voiceStatus.add(VoiceStatus(
      playing: hasVoice && _voice.playing && !completed,
      loading: hasVoice && (ps == ProcessingState.loading || ps == ProcessingState.buffering),
      completed: completed,
      position: _voice.position,
      duration: _voice.duration,
      speed: _voice.speed,
    ));

    final playing = (hasVoice && _voice.playing && !completed) || _loopsPlaying;
    playbackState.add(PlaybackState(
      controls: [
        if (hasVoice) MediaControl.rewind,
        if (playing) MediaControl.pause else MediaControl.play,
        if (hasVoice) MediaControl.fastForward else MediaControl.stop,
      ],
      systemActions: {
        if (hasVoice) ...{MediaAction.seek, MediaAction.seekForward, MediaAction.seekBackward},
      },
      androidCompactActionIndices: hasVoice ? const [0, 1, 2] : const [0, 1],
      processingState: !hasVoice && _loops.isEmpty
          ? AudioProcessingState.idle
          : hasVoice
              ? switch (ps) {
                  ProcessingState.idle => AudioProcessingState.idle,
                  ProcessingState.loading => AudioProcessingState.loading,
                  ProcessingState.buffering => AudioProcessingState.buffering,
                  ProcessingState.ready => AudioProcessingState.ready,
                  ProcessingState.completed => AudioProcessingState.completed,
                }
              : AudioProcessingState.ready,
      playing: playing,
      updatePosition: hasVoice ? _voice.position : Duration.zero,
      bufferedPosition: hasVoice ? _voice.bufferedPosition : Duration.zero,
      speed: hasVoice ? _voice.speed : 1,
    ));
  }

  /// The lock screen needs a file or web URI, so bundled art is copied to
  /// the cache once.
  Future<Uri?> _artUri(String? asset) async {
    if (asset == null) return null;
    if (!isAssetPath(asset)) return Uri.file(asset);
    try {
      final dir = await getApplicationCacheDirectory();
      final file = File('${dir.path}/art/${asset.split('/').last}');
      if (!file.existsSync()) {
        final data = await rootBundle.load(asset);
        await file.create(recursive: true);
        await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      }
      return file.uri;
    } on Object {
      return null;
    }
  }
}

class _Loop {
  _Loop(this.player, this.volume);

  final AudioPlayer player;
  double volume;
}
