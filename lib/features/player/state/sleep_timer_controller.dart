import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audio_backend.dart';
import '../data/sleep_timer.dart';
import 'mixer_controller.dart';
import 'player_controller.dart';

/// Current time; overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// One sleep timer for everything (voice and sounds). In the last 10 s it
/// fades all audio out, then pauses it and turns itself off.
class SleepTimerController extends Notifier<SleepTimerState> {
  static const tickEvery = Duration(milliseconds: 250);

  Timer? _ticker;
  double _volume = 1;

  @override
  SleepTimerState build() {
    ref.onDispose(() => _ticker?.cancel());
    // End of track: stop once the voice track finishes.
    ref.listen(playerProvider.select((s) => s.status.completed), (was, done) {
      if (done && state.endOfTrack) _finish();
    });
    return const SleepTimerState.off();
  }

  void set(SleepTimerChoice choice) {
    final now = ref.read(clockProvider)();
    state = choice.endOfTrack
        ? const SleepTimerState.endOfTrack()
        : SleepTimerState.at(now.add(Duration(minutes: choice.minutes!)));
    _ticker?.cancel();
    _ticker = Timer.periodic(tickEvery, (_) => tick());
    tick();
  }

  void cancel() {
    _ticker?.cancel();
    _ticker = null;
    state = const SleepTimerState.off();
    _setVolume(1);
  }

  /// Time left (timed choices), or what's left of the track (end of track).
  Duration? remaining() {
    if (state.endOfTrack) {
      final p = ref.read(playerProvider);
      final d = p.duration;
      if (p.track == null || d == null) return null;
      final left = d - p.status.position;
      return left.isNegative ? Duration.zero : left;
    }
    return state.remaining(ref.read(clockProvider)());
  }

  @visibleForTesting
  void tick() {
    if (!state.active) return;
    final left = remaining();
    if (left == null) {
      // End of track with nothing playing: nothing to time.
      if (ref.read(playerProvider).track == null) cancel();
      return;
    }
    if (!state.endOfTrack && left <= Duration.zero) {
      _finish();
      return;
    }
    _setVolume(SleepTimerState.fadeVolume(left));
  }

  Future<void> _finish() async {
    _ticker?.cancel();
    _ticker = null;
    state = const SleepTimerState.off();
    final player = ref.read(playerProvider);
    if (player.status.playing) await ref.read(playerProvider.notifier).toggle();
    await ref.read(mixerProvider.notifier).pause(by: MixStop.timer);
    _setVolume(1);
  }

  void _setVolume(double v) {
    if (v == _volume) return;
    _volume = v;
    ref.read(audioBackendProvider).setMasterVolume(v);
  }
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerController, SleepTimerState>(SleepTimerController.new);
