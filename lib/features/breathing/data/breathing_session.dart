import 'breathing_pattern.dart';
import 'breathing_timeline.dart';

enum SessionStage { getReady, breathing, paused, finished }

/// A breathing session's clock: a 3-second "Get ready" count-in, then the
/// timeline. Pausing freezes it. Time comes from outside ([now]), so it is
/// exact and testable.
class BreathingSession {
  BreathingSession({required this.pattern, required int minutes, required DateTime now})
      : timeline = BreathingTimeline(pattern, pattern.cyclesFor(minutes)),
        _startedAt = now;

  static const getReady = Duration(seconds: 3);

  final BreathingPattern pattern;
  final BreathingTimeline timeline;

  DateTime _startedAt;
  Duration _pausedTotal = Duration.zero;
  DateTime? _pausedAt;
  bool _ended = false;
  Duration? _endedElapsed;

  Duration get total => timeline.total;
  bool get isPaused => _pausedAt != null;

  /// Time since start, minus pauses (includes the count-in).
  Duration _clock(DateTime now) {
    final until = _pausedAt ?? now;
    final d = until.difference(_startedAt) - _pausedTotal;
    return d.isNegative ? Duration.zero : d;
  }

  /// Breathing time done (0 during the count-in).
  Duration elapsed(DateTime now) {
    if (_endedElapsed != null) return _endedElapsed!;
    final d = _clock(now) - getReady;
    if (d.isNegative) return Duration.zero;
    return d > total ? total : d;
  }

  SessionStage stage(DateTime now) {
    if (_ended || elapsed(now) >= total) return SessionStage.finished;
    if (isPaused) return SessionStage.paused;
    return _clock(now) < getReady ? SessionStage.getReady : SessionStage.breathing;
  }

  /// Seconds left in the count-in: 3, 2, 1.
  int getReadyCount(DateTime now) {
    final left = getReady - _clock(now);
    return left.isNegative ? 0 : (left.inMilliseconds + 999) ~/ 1000;
  }

  BreathFrame frame(DateTime now) => timeline.at(elapsed(now));

  void pause(DateTime now) {
    if (isPaused || stage(now) == SessionStage.finished) return;
    _pausedAt = now;
  }

  void resume(DateTime now) {
    final p = _pausedAt;
    if (p == null) return;
    _pausedTotal += now.difference(p);
    _pausedAt = null;
  }

  /// End early (or confirm the end). Freezes the time done.
  void end(DateTime now) {
    _endedElapsed = elapsed(now);
    _ended = true;
  }

  /// Start over with the same pattern and length.
  void restart(DateTime now) {
    _startedAt = now;
    _pausedTotal = Duration.zero;
    _pausedAt = null;
    _ended = false;
    _endedElapsed = null;
  }
}
