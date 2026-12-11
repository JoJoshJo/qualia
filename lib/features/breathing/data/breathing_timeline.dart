import 'breathing_pattern.dart';

/// Where a session is at a moment in time.
class BreathFrame {
  const BreathFrame({
    required this.phase,
    required this.phaseIndex,
    required this.cycle,
    required this.phaseElapsed,
    required this.elapsed,
    required this.total,
  });

  final BreathPhase phase;

  /// Index into the pattern's phases.
  final int phaseIndex;

  /// 0-based breath number.
  final int cycle;
  final Duration phaseElapsed;
  final Duration elapsed;
  final Duration total;

  bool get done => elapsed >= total;
  Duration get phaseRemaining => phase.duration - phaseElapsed;
  Duration get remaining => total - elapsed;

  /// 0–1 through the current phase.
  double get phaseProgress =>
      (phaseElapsed.inMicroseconds / phase.duration.inMicroseconds).clamp(0.0, 1.0);

  /// 0–1 of the session left (the thin ring).
  double get remainingFraction =>
      total.inMicroseconds == 0 ? 0 : (remaining.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0);

  /// Blob size 0–1, eased.
  double get size => phase.sizeAt(phaseProgress);

  /// Whole seconds left in the phase, counting down 4, 3, 2, 1.
  int get countdown {
    final ms = phaseRemaining.inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  /// "Breathe in · 3"
  String get caption => '${phase.label} · $countdown';
}

/// Maps elapsed time to a [BreathFrame] for [cycles] repeats of [pattern].
class BreathingTimeline {
  BreathingTimeline(this.pattern, this.cycles);

  final BreathingPattern pattern;
  final int cycles;

  Duration get total => pattern.cycle * cycles;

  BreathFrame at(Duration elapsed) {
    final e = elapsed < Duration.zero ? Duration.zero : elapsed;
    if (e >= total) {
      // Finished: hold the last frame (end of the final phase).
      final last = pattern.phases.length - 1;
      return BreathFrame(
        phase: pattern.phases[last],
        phaseIndex: last,
        cycle: cycles - 1,
        phaseElapsed: pattern.phases[last].duration,
        elapsed: total,
        total: total,
      );
    }
    final cycleLen = pattern.cycle;
    final cycle = e.inMicroseconds ~/ cycleLen.inMicroseconds;
    var inCycle = e - cycleLen * cycle;
    for (var i = 0; i < pattern.phases.length; i++) {
      final p = pattern.phases[i];
      if (inCycle < p.duration) {
        return BreathFrame(
          phase: p,
          phaseIndex: i,
          cycle: cycle,
          phaseElapsed: inCycle,
          elapsed: e,
          total: total,
        );
      }
      inCycle -= p.duration;
    }
    return at(total); // Unreachable: inCycle is always < the cycle length.
  }

  /// Every phase start, in order, over the whole session (for tests / ticks).
  Iterable<(Duration start, BreathPhase phase)> get schedule sync* {
    var t = Duration.zero;
    for (var c = 0; c < cycles; c++) {
      for (final p in pattern.phases) {
        yield (t, p);
        t += p.duration;
      }
    }
  }
}
