/// Personal plan (FEATURES §6, SCHEMA "Personal plan"). Kept on the phone
/// for now; mirrors the `plans` and `plan_items` tables.
library;

enum PlanGoal {
  stress('Less stress'),
  sleep('Better sleep'),
  focus('Focus'),
  calmer('Feel calmer'),
  reflection('Self-reflection');

  const PlanGoal(this.label);
  final String label;
}

enum PlanExperience {
  newcomer('New to this'),
  some('Tried a bit'),
  regular('I practice regularly');

  const PlanExperience(this.label);
  final String label;
}

enum PlanTimeOfDay {
  morning('Morning', ReminderTime(8, 0)),
  midday('Midday', ReminderTime(12, 30)),
  evening('Evening', ReminderTime(18, 30)),
  bed('Before bed', ReminderTime(21, 30));

  const PlanTimeOfDay(this.label, this.reminder);
  final String label;

  /// Default reminder for this part of the day.
  final ReminderTime reminder;
}

enum PlanHelp {
  breathing('Breathing'),
  sounds('Nature sounds'),
  guided('Guided audio');

  const PlanHelp(this.label);
  final String label;
}

const planMinuteOptions = [3, 5, 10, 20];
const planDayOptions = [3, 5, 7];
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const weekdayLetter = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// 0 = Monday … 6 = Sunday.
int weekdayOf(DateTime d) => d.weekday - 1;

/// Midnight on the Monday of [d]'s week.
DateTime weekStart(DateTime d) => DateTime(d.year, d.month, d.day - weekdayOf(d));

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// The quiz answers.
class PlanAnswers {
  const PlanAnswers({
    required this.goal,
    required this.experience,
    required this.minutes,
    required this.time,
    required this.helps,
    this.days = 5,
  });

  factory PlanAnswers.fromJson(Map<String, Object?> j) => PlanAnswers(
        goal: PlanGoal.values.byName(j['goal']! as String),
        experience: PlanExperience.values.byName(j['experience']! as String),
        minutes: j['minutes']! as int,
        time: PlanTimeOfDay.values.byName(j['time']! as String),
        helps: {for (final h in (j['helps']! as List)) PlanHelp.values.byName(h as String)},
        days: j['days']! as int,
      );

  final PlanGoal goal;
  final PlanExperience experience;

  /// Time per day: 3, 5, 10 or 20.
  final int minutes;
  final PlanTimeOfDay time;

  /// 1–3 of breathing / sounds / guided audio.
  final Set<PlanHelp> helps;

  /// Days per week: 3, 5 or 7.
  final int days;

  Map<String, Object?> toJson() => {
        'goal': goal.name,
        'experience': experience.name,
        'minutes': minutes,
        'time': time.name,
        'helps': [for (final h in helps) h.name],
        'days': days,
      };
}

enum ActivityType {
  breathing('Breathing'),
  sound('Sound'),
  audio('Guided audio');

  const ActivityType(this.label);
  final String label;
}

/// One thing to do on a plan day (a `plan_items` row).
class PlanActivity {
  const PlanActivity({
    required this.type,
    required this.ref,
    required this.minutes,
    required this.title,
  });

  factory PlanActivity.fromJson(Map<String, Object?> j) => PlanActivity(
        type: ActivityType.values.byName(j['type']! as String),
        ref: j['ref']! as String,
        minutes: j['minutes']! as int,
        title: j['title']! as String,
      );

  final ActivityType type;

  /// Breathing pattern id, sound id or audio post id.
  final String ref;
  final int minutes;

  /// "Calm breathing", "Rain", "Into the night".
  final String title;

  Map<String, Object?> toJson() => {'type': type.name, 'ref': ref, 'minutes': minutes, 'title': title};

  @override
  bool operator ==(Object other) =>
      other is PlanActivity && other.type == type && other.ref == ref && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(type, ref, minutes);

  @override
  String toString() => '${type.name}:$ref/${minutes}m';
}

/// One weekday. Rest days keep their activities so a day can be switched
/// back on without losing them.
class PlanDay {
  const PlanDay({required this.weekday, required this.active, required this.activities});

  factory PlanDay.fromJson(Map<String, Object?> j) => PlanDay(
        weekday: j['weekday']! as int,
        active: j['active']! as bool,
        activities: [
          for (final a in (j['activities']! as List))
            PlanActivity.fromJson((a as Map).cast<String, Object?>()),
        ],
      );

  /// 0 = Monday … 6 = Sunday.
  final int weekday;
  final bool active;
  final List<PlanActivity> activities;

  int get minutes => activities.fold(0, (sum, a) => sum + a.minutes);

  PlanDay copyWith({bool? active, List<PlanActivity>? activities}) => PlanDay(
        weekday: weekday,
        active: active ?? this.active,
        activities: activities ?? this.activities,
      );

  Map<String, Object?> toJson() => {
        'weekday': weekday,
        'active': active,
        'activities': [for (final a in activities) a.toJson()],
      };
}

class ReminderTime {
  const ReminderTime(this.hour, this.minute);

  factory ReminderTime.fromJson(Map<String, Object?> j) =>
      ReminderTime(j['hour']! as int, j['minute']! as int);

  final int hour;
  final int minute;

  Map<String, Object?> toJson() => {'hour': hour, 'minute': minute};

  @override
  bool operator ==(Object other) => other is ReminderTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class Plan {
  const Plan({
    required this.answers,
    required this.days,
    required this.reminder,
    this.remindersOn = false,
  });

  factory Plan.fromJson(Map<String, Object?> j) => Plan(
        answers: PlanAnswers.fromJson((j['answers']! as Map).cast<String, Object?>()),
        days: [
          for (final d in (j['days']! as List)) PlanDay.fromJson((d as Map).cast<String, Object?>()),
        ],
        reminder: ReminderTime.fromJson((j['reminder']! as Map).cast<String, Object?>()),
        remindersOn: j['remindersOn']! as bool,
      );

  final PlanAnswers answers;

  /// Always 7, Monday first.
  final List<PlanDay> days;
  final ReminderTime reminder;
  final bool remindersOn;

  PlanDay day(int weekday) => days[weekday];
  PlanDay dayOf(DateTime d) => days[weekdayOf(d)];
  int get activeDays => days.where((d) => d.active).length;

  Plan copyWith({List<PlanDay>? days, ReminderTime? reminder, bool? remindersOn}) => Plan(
        answers: answers,
        days: days ?? this.days,
        reminder: reminder ?? this.reminder,
        remindersOn: remindersOn ?? this.remindersOn,
      );

  Plan withDay(PlanDay day) => copyWith(days: [for (final d in days) d.weekday == day.weekday ? day : d]);

  Map<String, Object?> toJson() => {
        'answers': answers.toJson(),
        'days': [for (final d in days) d.toJson()],
        'reminder': reminder.toJson(),
        'remindersOn': remindersOn,
      };
}
