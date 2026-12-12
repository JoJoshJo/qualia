import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/storage/safe_json.dart';
import '../../audio/data/audio_repository.dart';
import '../data/plan_generator.dart';
import '../data/plan_models.dart';
import '../data/plan_reminders.dart';

/// The user's plan, saved on the phone. Null until the quiz is done.
/// Every change is saved and the reminders rescheduled. Guided audio comes
/// from Stan's published posts: when one is unpublished or deleted, the
/// plan swaps it for a sound and saves that.
class PlanController extends Notifier<Plan?> {
  static const key = 'plan';

  @override
  Plan? build() {
    final j = SafeJson.map(SafeJson.string(ref.watch(sharedPreferencesProvider), key));
    Plan? plan;
    try {
      plan = j == null ? null : Plan.fromJson(j);
    } catch (_) {
      return null;
    }
    final published = ref.watch(audioPostsProvider).value;
    if (plan == null || published == null) return plan;
    final fixed = PlanGenerator.withoutMissingAudio(plan, published);
    if (!identical(fixed, plan)) Future.microtask(() => _save(fixed));
    return fixed;
  }

  /// Builds a plan from the quiz. Retaking keeps reminders on if they were.
  Future<void> create(PlanAnswers answers) async {
    final plan = PlanGenerator.generate(answers, audio: await ref.read(audioPostsProvider.future));
    await _save(plan.copyWith(remindersOn: state?.remindersOn ?? false));
  }

  Future<void> setDayActive(int weekday, bool active) async {
    final plan = state;
    if (plan == null) return;
    await _save(plan.withDay(plan.day(weekday).copyWith(active: active)));
  }

  Future<void> swap(int weekday, int index, PlanActivity activity) async {
    final plan = state;
    if (plan == null) return;
    final day = plan.day(weekday);
    final list = [...day.activities]..[index] = activity;
    await _save(plan.withDay(day.copyWith(activities: list)));
  }

  Future<void> setReminderTime(ReminderTime time) async {
    final plan = state;
    if (plan == null) return;
    await _save(plan.copyWith(reminder: time));
  }

  /// Turning reminders on asks for permission first; if refused they stay
  /// off. Returns whether reminders are on.
  Future<bool> setReminders(bool on) async {
    final plan = state;
    if (plan == null) return false;
    if (on && !await ref.read(planRemindersProvider).requestPermission()) return false;
    await _save(plan.copyWith(remindersOn: on));
    return on;
  }

  Future<void> _save(Plan plan) async {
    state = plan;
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode(plan.toJson()));
    await ref.read(planRemindersProvider).schedule(PlanReminderRules.slots(plan));
  }
}

final planProvider = NotifierProvider<PlanController, Plan?>(PlanController.new);
