import '../../breathing/data/practice_log.dart';
import '../../plan/data/plan_models.dart' show sameDay, weekStart, weekdayOf;

/// Sessions by kind, for "this week" and all time.
class SessionCounts {
  const SessionCounts({this.breathing = 0, this.sounds = 0, this.audio = 0});

  final int breathing;
  final int sounds;
  final int audio;

  int get total => breathing + sounds + audio;
}

/// Progress from the session log (all local time). Pure, so it's easy to test.
///
/// * Minutes are time practiced, not added up per session: a mix of three
///   sounds, or rain under a breathing session, counts once. Seconds are
///   totalled first and rounded to the nearest minute once at the end.
/// * Several sounds playing together are one sound session; sound that
///   played only under a breathing session isn't a session of its own.
/// * A week runs Monday 00:00 to Sunday 23:59, local time. A session
///   belongs to the day it finished.
/// * Podcast episodes count once each when played to 90% (logged by the
///   player); they're listening, not practice, so not in minutes.
abstract final class ProgressStats {
  /// Seconds of slack when deciding sound was "under" a breathing session.
  static const _slack = Duration(seconds: 5);

  static List<PracticeSession> _practice(Iterable<PracticeSession> log) =>
      [for (final s in log) if (s.isPractice) s];

  static ({DateTime start, DateTime end}) _span(PracticeSession s) =>
      (start: s.date.subtract(Duration(seconds: s.seconds)), end: s.date);

  /// Total seconds covered by [sessions], overlaps counted once.
  static int _unionSeconds(Iterable<PracticeSession> sessions) {
    final spans = [for (final s in sessions) _span(s)]..sort((a, b) => a.start.compareTo(b.start));
    var total = Duration.zero;
    DateTime? start;
    DateTime? end;
    for (final sp in spans) {
      if (end == null || sp.start.isAfter(end)) {
        if (start != null) total += end!.difference(start);
        start = sp.start;
        end = sp.end;
      } else if (sp.end.isAfter(end)) {
        end = sp.end;
      }
    }
    if (start != null) total += end!.difference(start);
    return total.inSeconds;
  }

  /// Nearest whole minute (30 s rounds up).
  static int minutes(int seconds) => (seconds / 60).round();

  static int minutesIn(Iterable<PracticeSession> log) => minutes(_unionSeconds(_practice(log)));

  static bool _inDay(PracticeSession s, DateTime day) => sameDay(s.date, day);

  /// Sessions finished between [from] (inclusive) and [to] (exclusive).
  static List<PracticeSession> between(Iterable<PracticeSession> log, DateTime from, DateTime to) =>
      [for (final s in log) if (!s.date.isBefore(from) && s.date.isBefore(to)) s];

  static DateTime _day(DateTime d, int plus) => DateTime(d.year, d.month, d.day + plus);

  /// Monday 00:00 of [now]'s week, and the next Monday.
  static ({DateTime from, DateTime to}) week(DateTime now) {
    final monday = weekStart(now);
    return (from: monday, to: _day(monday, 7));
  }

  static List<PracticeSession> thisWeek(Iterable<PracticeSession> log, DateTime now) {
    final w = week(now);
    return between(log, w.from, w.to);
  }

  static int minutesOn(Iterable<PracticeSession> log, DateTime day) =>
      minutesIn([for (final s in log) if (_inDay(s, day)) s]);

  static int weekMinutes(Iterable<PracticeSession> log, DateTime now) => minutesIn(thisWeek(log, now));

  /// Weekdays (0 = Monday … 6 = Sunday) this week with any practice.
  static Set<int> weekDays(Iterable<PracticeSession> log, DateTime now) =>
      {for (final s in _practice(thisWeek(log, now))) weekdayOf(s.date)};

  static SessionCounts counts(Iterable<PracticeSession> log) {
    final practice = _practice(log);
    final breaths = [for (final s in practice) if (s.type == PracticeSession.breathing) _span(s)];
    // Group overlapping sounds into one session each.
    final sounds = [for (final s in practice) if (s.type == PracticeSession.sound) _span(s)]
      ..sort((a, b) => a.start.compareTo(b.start));
    final groups = <({DateTime start, DateTime end})>[];
    for (final sp in sounds) {
      final last = groups.lastOrNull;
      if (last != null && !sp.start.isAfter(last.end)) {
        groups[groups.length - 1] = (start: last.start, end: sp.end.isAfter(last.end) ? sp.end : last.end);
      } else {
        groups.add(sp);
      }
    }
    bool underBreathing(({DateTime start, DateTime end}) g) => breaths.any(
        (b) => !g.start.isBefore(b.start.subtract(_slack)) && !g.end.isAfter(b.end.add(_slack)));
    return SessionCounts(
      breathing: breaths.length,
      sounds: groups.where((g) => !underBreathing(g)).length,
      audio: practice.where((s) => s.type == PracticeSession.audio).length,
    );
  }

  /// Different episodes played to 90%, ever.
  static int episodesFinished(Iterable<PracticeSession> log) =>
      {for (final s in log) if (s.type == PracticeSession.episode) s.pattern}.length;

  /// Minutes per day for the last [days] days, oldest first, today last.
  static List<({DateTime day, int minutes})> daily(Iterable<PracticeSession> log, DateTime now,
      {int days = 28}) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = days - 1; i >= 0; i--)
        (day: _day(today, -i), minutes: minutesOn(log, _day(today, -i))),
    ];
  }

  /// Gentle line for the week: no streaks, nothing about missed days.
  static String weekLine(int days) => switch (days) {
        0 => 'A fresh week. Begin whenever you like.',
        1 => '1 day this week. A good start.',
        7 => 'Every day this week. Lovely.',
        >= 5 => '$days days this week. Lovely, steady practice.',
        _ => '$days days this week. Nice rhythm.',
      };
}
