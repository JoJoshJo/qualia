import '../../breathing/data/practice_log.dart';
import 'plan_models.dart';

/// When plan activities count as done, from the saved practice sessions:
/// * breathing: a session of that pattern finished (saved, so ≥ 30 s);
/// * sound: that sound played for at least the planned minutes that day
///   (pauses allowed, a few seconds of slack for the fade-out);
/// * guided audio: played to the end or 90% (only then is it saved).
///
/// Gentle by design: a day is "practiced" if anything was done that day;
/// missed days simply aren't counted. There's no streak to break.
abstract final class PlanProgress {
  static const soundSlackSeconds = 5;

  static List<PracticeSession> _on(DateTime day, List<PracticeSession> log) =>
      [for (final s in log) if (s.isPractice && sameDay(s.date, day)) s];

  static bool isDone(PlanActivity a, DateTime day, List<PracticeSession> log) {
    final today = _on(day, log);
    switch (a.type) {
      case ActivityType.breathing:
        return today.any((s) =>
            s.type == PracticeSession.breathing &&
            s.pattern == a.ref &&
            s.seconds >= PracticeLog.minSeconds);
      case ActivityType.sound:
        final seconds = today
            .where((s) => s.type == PracticeSession.sound && s.pattern == a.ref)
            .fold(0, (sum, s) => sum + s.seconds);
        return seconds + soundSlackSeconds >= a.minutes * 60;
      case ActivityType.audio:
        return today.any((s) => s.type == PracticeSession.audio && s.pattern == a.ref);
    }
  }

  static bool practicedOn(DateTime day, List<PracticeSession> log) => _on(day, log).isNotEmpty;

  /// Weekdays (0 = Monday) of [today]'s week with practice, up to today.
  static Set<int> practicedThisWeek(DateTime today, List<PracticeSession> log) {
    final monday = weekStart(today);
    return {
      for (var w = 0; w <= weekdayOf(today); w++)
        if (practicedOn(DateTime(monday.year, monday.month, monday.day + w), log)) w,
    };
  }

  /// "Week so far: 3 of 5 days". Practice on a rest day counts too, capped
  /// at the plan's days.
  static ({int done, int planned}) weekSoFar(Plan plan, DateTime today, List<PracticeSession> log) {
    final planned = plan.activeDays;
    final done = practicedThisWeek(today, log).length;
    return (done: done > planned ? planned : done, planned: planned);
  }
}
