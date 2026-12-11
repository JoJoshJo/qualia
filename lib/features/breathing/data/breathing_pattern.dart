import 'dart:math' as math;

enum BreathPhaseKind { inhale, topUp, hold, exhale, holdEmpty }

/// One step of a pattern. The blob goes from [from] to [to] (0 = empty
/// lungs / small, 1 = full / big) over [seconds].
class BreathPhase {
  const BreathPhase(this.kind, this.seconds, {required this.from, required this.to});

  const BreathPhase.inhale(int seconds, {double to = 1})
      : this(BreathPhaseKind.inhale, seconds, from: 0, to: to);
  const BreathPhase.topUp(int seconds, {double from = 0.75})
      : this(BreathPhaseKind.topUp, seconds, from: from, to: 1);
  const BreathPhase.holdFull(int seconds) : this(BreathPhaseKind.hold, seconds, from: 1, to: 1);
  const BreathPhase.exhale(int seconds) : this(BreathPhaseKind.exhale, seconds, from: 1, to: 0);
  const BreathPhase.holdEmpty(int seconds)
      : this(BreathPhaseKind.holdEmpty, seconds, from: 0, to: 0);

  final BreathPhaseKind kind;
  final int seconds;
  final double from;
  final double to;

  Duration get duration => Duration(seconds: seconds);

  String get label => switch (kind) {
        BreathPhaseKind.inhale => 'Breathe in',
        BreathPhaseKind.topUp => 'In again',
        BreathPhaseKind.hold || BreathPhaseKind.holdEmpty => 'Hold',
        BreathPhaseKind.exhale => 'Breathe out',
      };

  /// Smooth (sine) ease from [from] to [to]; [t] is 0–1 through the phase.
  double sizeAt(double t) {
    final e = 0.5 - math.cos(math.pi * t.clamp(0.0, 1.0)) / 2;
    return from + (to - from) * e;
  }
}

class BreathingPattern {
  const BreathingPattern({
    required this.id,
    required this.name,
    required this.goodFor,
    required this.phases,
    this.fixedMinutes,
    this.caution,
  });

  final String id;
  final String name;

  /// Short "good for…" line on the setup card.
  final String goodFor;
  final List<BreathPhase> phases;

  /// Set when the pattern has its own length (Quick reset: 1 min).
  final int? fixedMinutes;

  /// Safety note shown before and during the session.
  final String? caution;

  Duration get cycle => phases.fold(Duration.zero, (a, p) => a + p.duration);

  /// "4-4-4-4"
  String get rhythm => phases.map((p) => p.seconds).join('-');

  /// Whole cycles that best fill [minutes] (at least one), so a session
  /// always ends at the end of a breath.
  int cyclesFor(int minutes) {
    final target = Duration(minutes: fixedMinutes ?? minutes).inMilliseconds;
    return math.max(1, (target / cycle.inMilliseconds).round());
  }

  static const calm = BreathingPattern(
    id: 'calm',
    name: 'Calm',
    goodFor: 'Good for settling stress: the out-breath is longer.',
    phases: [BreathPhase.inhale(4), BreathPhase.exhale(6)],
  );

  static const box = BreathingPattern(
    id: 'box',
    name: 'Box breathing',
    goodFor: 'Good for focus: even and steady.',
    phases: [
      BreathPhase.inhale(4),
      BreathPhase.holdFull(4),
      BreathPhase.exhale(4),
      BreathPhase.holdEmpty(4),
    ],
  );

  static const fourSevenEight = BreathingPattern(
    id: '478',
    name: '4-7-8',
    goodFor: 'Good for winding down before sleep.',
    phases: [BreathPhase.inhale(4), BreathPhase.holdFull(7), BreathPhase.exhale(8)],
    caution: 'Stop if you feel dizzy.',
  );

  /// Physiological sigh: two inhales through the nose, one long exhale.
  static const quickReset = BreathingPattern(
    id: 'reset',
    name: 'Quick reset',
    goodFor: 'Good for a fast reset: two short inhales, one long exhale.',
    phases: [BreathPhase.inhale(2, to: 0.75), BreathPhase.topUp(1), BreathPhase.exhale(6)],
    fixedMinutes: 1,
  );

  static const all = [calm, box, fourSevenEight, quickReset];

  static BreathingPattern byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => calm);
}

/// Session lengths offered on the setup screen.
const breathingLengths = [1, 3, 5, 10];
