import 'dart:math' as math;

import '../../audio/data/audio_post.dart';
import '../../breathing/data/breathing_pattern.dart';
import '../../meditate/data/meditate_catalog.dart';
import 'plan_models.dart';

/// Builds a 7-day plan from the quiz answers using fixed rules (no AI):
///
/// * **Goal** picks the activities: sleep → 4-7-8 or Calm with rain / night
///   (and Before bed suggested as the best time); stress → Calm or Box with
///   ocean / forest; focus → Box (Morning suggested); calmer → Calm with sounds;
///   self-reflection → guided audio with a quiet sound.
/// * **What helps** limits the activity types to the ones picked.
/// * **Experience** sets the length (new = shorter, regular = the full time)
///   and the variety (new repeats one thing, tried-a-bit alternates two,
///   regulars rotate through everything).
/// * **Days per week** spreads the rest days evenly.
/// * Each day has 1 activity, or 2 when the time is 10 min or more.
abstract final class PlanGenerator {
  static Plan generate(PlanAnswers a, {required List<AudioPost> audio}) => Plan(
        answers: a,
        days: [
          for (var w = 0; w < 7; w++)
            PlanDay(
              weekday: w,
              active: activeWeekdays(a.days).contains(w),
              activities: activitiesFor(a, w, audio: audio),
            ),
        ],
        reminder: reminderFor(a),
      );

  /// Plan days spread evenly over the week (0 = Monday).
  /// 7 → every day; 5 → rest Thu + Sun; 3 → Mon, Wed, Fri.
  static Set<int> activeWeekdays(int days) {
    final n = days.clamp(1, 7);
    return {for (var i = 0; i < n; i++) (i * 7 / n).floor()};
  }

  /// The reminder is always the "Best time" answer.
  static ReminderTime reminderFor(PlanAnswers a) => a.time.reminder;

  /// The answer pre-selected on the "Best time" question: Before bed for
  /// sleep, Morning for focus, none otherwise. The user can pick another.
  static PlanTimeOfDay? suggestedTime(PlanGoal? goal) => switch (goal) {
        PlanGoal.sleep => PlanTimeOfDay.bed,
        PlanGoal.focus => PlanTimeOfDay.morning,
        _ => null,
      };

  /// Minutes actually planned per day: newcomers start shorter.
  static int budget(int minutes, PlanExperience e) => switch (e) {
        PlanExperience.newcomer => switch (minutes) { <= 5 => 3, 10 => 5, _ => 10 },
        PlanExperience.some => minutes >= 20 ? 15 : minutes,
        PlanExperience.regular => minutes,
      };

  static int activitiesPerDay(int minutes) => minutes >= 10 ? 2 : 1;

  /// Activity types in the goal's order, limited to what helps.
  static List<ActivityType> types(PlanAnswers a) {
    final order = a.goal == PlanGoal.reflection
        ? const [ActivityType.audio, ActivityType.sound, ActivityType.breathing]
        : const [ActivityType.breathing, ActivityType.sound, ActivityType.audio];
    final allowed = {
      if (a.helps.contains(PlanHelp.breathing)) ActivityType.breathing,
      if (a.helps.contains(PlanHelp.sounds)) ActivityType.sound,
      if (a.helps.contains(PlanHelp.guided)) ActivityType.audio,
    };
    final picked = [for (final t in order) if (allowed.contains(t)) t];
    return picked.isEmpty ? order : picked;
  }

  // Goal-shaped pools, best fit first.
  static List<String> patternPool(PlanAnswers a) => _vary(a.experience, switch (a.goal) {
        // 4-7-8's long hold is a lot for a first week; newcomers start on Calm.
        PlanGoal.sleep => a.experience == PlanExperience.newcomer ? ['calm', '478'] : ['478', 'calm'],
        PlanGoal.stress => ['calm', 'box'],
        PlanGoal.focus => ['box', 'calm'],
        PlanGoal.calmer => ['calm', 'box'],
        PlanGoal.reflection => ['calm', '478'],
      }, [for (final p in BreathingPattern.all) p.id]);

  static List<String> soundPool(PlanAnswers a) => _vary(a.experience, switch (a.goal) {
        PlanGoal.sleep => ['rain', 'night'],
        PlanGoal.stress => ['ocean', 'forest'],
        PlanGoal.focus => ['forest', 'wind'],
        PlanGoal.calmer => ['rain', 'ocean', 'forest', 'night', 'fire', 'wind'],
        // Quiet sounds under reflection.
        PlanGoal.reflection => ['night', 'wind'],
      }, [for (final s in MeditateCatalog.sounds) s.id]);

  static List<AudioPost> audioPool(PlanAnswers a, List<AudioPost> audio) {
    final cats = switch (a.goal) {
      PlanGoal.sleep => [AudioCategory.sleep],
      PlanGoal.stress => [AudioCategory.talk, AudioCategory.meditation],
      PlanGoal.focus || PlanGoal.calmer => [AudioCategory.meditation],
      PlanGoal.reflection => [AudioCategory.meditation, AudioCategory.talk],
    };
    // By category fit, shortest first (easier to start with).
    final fit = [
      for (final c in cats)
        ...(audio.where((p) => p.category == c).toList()..sort((x, y) => x.durationSec.compareTo(y.durationSec))),
    ];
    final ids = _vary(a.experience, [for (final p in fit) p.id], [for (final p in audio) p.id]);
    return [for (final id in ids) audio.firstWhere((p) => p.id == id)];
  }

  /// New: the one best pick. Tried a bit: alternate two. Regular: the goal's
  /// picks, then everything else for variety.
  static List<String> _vary(PlanExperience e, List<String> pool, List<String> everything) =>
      switch (e) {
        PlanExperience.newcomer => pool.take(1).toList(),
        PlanExperience.some => pool.take(2).toList(),
        PlanExperience.regular => [...pool, ...everything.where((x) => !pool.contains(x))],
      };

  /// The activities for weekday [w] (0 = Monday). Picks rotate by weekday so
  /// a plan with variety doesn't repeat the same thing every day.
  static List<PlanActivity> activitiesFor(PlanAnswers a, int w, {required List<AudioPost> audio}) {
    final total = budget(a.minutes, a.experience);
    final count = activitiesPerDay(a.minutes);
    final kinds = types(a);
    // Regulars with one activity a day also rotate the type.
    final start = a.experience == PlanExperience.regular && count == 1 ? w % kinds.length : 0;

    final out = <PlanActivity>[];
    var left = total;
    for (var slot = 0; slot < count && left >= 1; slot++) {
      final last = slot == count - 1;
      PlanActivity? pick;
      // Try the slot's type first, then the others (e.g. no audio fits).
      for (var k = 0; k < kinds.length && pick == null; k++) {
        final type = kinds[(start + slot + k) % kinds.length];
        final onlyChoice = kinds.length == 1 || k == kinds.length - 1;
        pick = _pick(a, type, w + slot, last ? left : _firstShare(type, total), audio, force: onlyChoice);
      }
      if (pick == null) break;
      out.add(pick);
      left -= pick.minutes;
    }
    return out;
  }

  /// How much of the day the first of two activities takes.
  static int _firstShare(ActivityType type, int total) => switch (type) {
        ActivityType.breathing => math.max(3, total ~/ 2),
        ActivityType.sound => (total / 2).round(),
        // Most of the time, with a minute or more of quiet sound after.
        ActivityType.audio => total - 1,
      };

  static PlanActivity? _pick(
    PlanAnswers a,
    ActivityType type,
    int index,
    int minutes,
    List<AudioPost> audio, {
    required bool force,
  }) {
    switch (type) {
      case ActivityType.breathing:
        final pool = patternPool(a);
        final p = BreathingPattern.byId(pool[index % pool.length]);
        return breathing(p, p.fixedMinutes ?? snapBreathing(minutes));
      case ActivityType.sound:
        final pool = soundPool(a);
        return sound(pool[index % pool.length], math.max(1, minutes));
      case ActivityType.audio:
        final pool = audioPool(a, audio);
        if (pool.isEmpty) return null;
        final fits = pool.where((p) => _minutesOf(p) <= minutes).toList();
        if (fits.isEmpty && !force) return null;
        final choice = fits.isNotEmpty
            ? fits[index % fits.length]
            : pool.reduce((x, y) => x.durationSec <= y.durationSec ? x : y);
        return guided(choice);
    }
  }

  /// Longest breathing length (1 / 3 / 5 / 10) that fits.
  static int snapBreathing(int minutes) =>
      breathingLengths.lastWhere((m) => m <= minutes, orElse: () => breathingLengths.first);

  static int _minutesOf(AudioPost p) => (p.durationSec / 60).ceil();

  static PlanActivity breathing(BreathingPattern p, int minutes) => PlanActivity(
        type: ActivityType.breathing,
        ref: p.id,
        minutes: minutes,
        title: p.name.contains('reath') || p.fixedMinutes != null ? p.name : '${p.name} breathing',
      );

  static PlanActivity sound(String id, int minutes) => PlanActivity(
        type: ActivityType.sound,
        ref: id,
        minutes: minutes,
        title: MeditateCatalog.sound(id)?.name ?? id,
      );

  static PlanActivity guided(AudioPost p) =>
      PlanActivity(type: ActivityType.audio, ref: p.id, minutes: _minutesOf(p), title: p.title);

  /// Stands in for a guided audio that's no longer published: a sound
  /// from the goal's pool at the same length (sounds fit any length).
  static PlanActivity replacement(PlanAnswers a, int weekday, PlanActivity gone) {
    final pool = soundPool(a);
    return sound(pool[weekday % pool.length], math.max(1, gone.minutes));
  }

  /// [plan] with every guided audio that isn't in [published] replaced,
  /// or [plan] itself when nothing needs to change.
  static Plan withoutMissingAudio(Plan plan, List<AudioPost> published) {
    final ids = {for (final p in published) p.id};
    bool gone(PlanActivity x) => x.type == ActivityType.audio && !ids.contains(x.ref);
    if (!plan.days.any((d) => d.activities.any(gone))) return plan;
    return plan.copyWith(days: [
      for (final d in plan.days)
        d.copyWith(activities: [
          for (final x in d.activities) gone(x) ? replacement(plan.answers, d.weekday, x) : x,
        ]),
    ]);
  }

  /// Everything a user can swap an activity for: every pattern, sound and
  /// piece of audio, at about the same length.
  static List<PlanActivity> swapOptions(PlanActivity current, {required List<AudioPost> audio}) {
    final m = current.minutes;
    return [
      for (final p in BreathingPattern.all) breathing(p, p.fixedMinutes ?? snapBreathing(m)),
      for (final s in MeditateCatalog.sounds) sound(s.id, m),
      for (final p in audio) guided(p),
    ].where((o) => o.type != current.type || o.ref != current.ref).toList();
  }
}
