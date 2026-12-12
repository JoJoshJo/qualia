import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/admin/data/roles.dart';
import 'package:qualia/features/admin/state/admin_controller.dart';
import 'package:qualia/features/audio/data/audio_post.dart';
import 'package:qualia/features/audio/data/audio_repository.dart';
import 'package:qualia/features/breathing/data/practice_log.dart';
import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/player/data/playable.dart';
import 'package:qualia/features/player/state/mixer_controller.dart';
import 'package:qualia/features/player/state/player_controller.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/features/plan/data/plan_generator.dart';
import 'package:qualia/features/plan/data/plan_models.dart';
import 'package:qualia/features/plan/data/plan_progress.dart';
import 'package:qualia/features/plan/data/plan_reminders.dart';
import 'package:qualia/features/plan/state/plan_controller.dart';
import 'package:qualia/features/plan/ui/plan_widgets.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;
import 'support/fake_audio_backend.dart';

PlanAnswers answers({
  PlanGoal goal = PlanGoal.stress,
  PlanExperience experience = PlanExperience.some,
  int minutes = 5,
  PlanTimeOfDay time = PlanTimeOfDay.evening,
  Set<PlanHelp> helps = const {PlanHelp.breathing, PlanHelp.sounds, PlanHelp.guided},
  int days = 5,
}) =>
    PlanAnswers(goal: goal, experience: experience, minutes: minutes, time: time, helps: helps, days: days);

Plan gen(PlanAnswers a) => PlanGenerator.generate(a, audio: mockAudioPosts);

class FakeReminders implements PlanReminders {
  bool allow = true;
  int permissionAsks = 0;
  final scheduled = <List<ReminderSlot>>[];
  final _opened = StreamController<void>.broadcast(sync: true);

  void tap() => _opened.add(null);

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allow;
  }

  @override
  Future<void> schedule(List<ReminderSlot> slots) async => scheduled.add(slots);
  @override
  Stream<void> get opened => _opened.stream;
  @override
  bool takeLaunchedFromReminder() => false;
}

void main() {
  // Thursday 10 Dec 2026.
  final thu = DateTime(2026, 12, 10, 9);

  group('generator: every goal × experience × days × time', () {
    for (final goal in PlanGoal.values) {
      for (final exp in PlanExperience.values) {
        for (final days in planDayOptions) {
          test('${goal.name} / ${exp.name} / $days days', () {
            for (final minutes in planMinuteOptions) {
              final a = answers(goal: goal, experience: exp, days: days, minutes: minutes);
              final plan = gen(a);
              final budget = PlanGenerator.budget(minutes, exp);

              expect(plan.days, hasLength(7));
              expect(plan.activeDays, days);
              for (final d in plan.days) {
                // 1 activity, or 2 from 10 min a day.
                expect(d.activities, hasLength(minutes >= 10 ? 2 : 1), reason: '$minutes min, day ${d.weekday}');
                expect(d.minutes, inInclusiveRange(1, budget), reason: '$minutes min, day ${d.weekday}: ${d.activities}');
              }

              final firsts = [for (final d in plan.days.where((d) => d.active)) d.activities.first];
              final refs = {
                for (final d in plan.days) ...d.activities.map((x) => x.ref),
              };
              if (exp == PlanExperience.newcomer) {
                // One familiar thing, every day.
                expect(firsts.toSet(), hasLength(1));
              }
              if (exp == PlanExperience.regular) {
                // Variety: more than one thing over the week.
                expect(refs.length, greaterThan(1));
              }

              // Goal shapes the picks (regulars rotate through everything).
              if (exp != PlanExperience.regular) {
                final patterns = {for (final d in plan.days) ...d.activities.where((x) => x.type == ActivityType.breathing).map((x) => x.ref)};
                final sounds = {for (final d in plan.days) ...d.activities.where((x) => x.type == ActivityType.sound).map((x) => x.ref)};
                switch (goal) {
                  case PlanGoal.sleep:
                    expect(patterns, everyElement(isIn(['478', 'calm'])));
                    expect(sounds, everyElement(isIn(['rain', 'night'])));
                  case PlanGoal.stress:
                    expect(patterns, everyElement(isIn(['calm', 'box'])));
                    expect(sounds, everyElement(isIn(['ocean', 'forest'])));
                  case PlanGoal.focus:
                    expect(patterns, everyElement(isIn(['box', 'calm'])));
                    expect(sounds, everyElement(isIn(['forest', 'wind'])));
                    if (exp == PlanExperience.newcomer) expect(patterns, {'box'});
                  case PlanGoal.calmer:
                    expect(patterns, everyElement(isIn(['calm', 'box'])));
                  case PlanGoal.reflection:
                    expect(sounds, everyElement(isIn(['night', 'wind'])));
                }
                if (goal != PlanGoal.reflection) {
                  expect(firsts.map((x) => x.type), everyElement(ActivityType.breathing));
                }
              }
              if (goal == PlanGoal.reflection) {
                // Guided audio leads whenever a piece fits the time.
                final first = firsts.first.type;
                expect(first, budget >= 10 ? ActivityType.audio : ActivityType.sound);
              }
            }
          });
        }
      }
    }

    test('reminder is always the "Best time" answer, whatever the goal', () {
      for (final goal in PlanGoal.values) {
        for (final time in PlanTimeOfDay.values) {
          expect(gen(answers(goal: goal, time: time)).reminder, time.reminder, reason: '${goal.name} / ${time.name}');
        }
      }
      expect(PlanTimeOfDay.morning.reminder, const ReminderTime(8, 0));
      expect(PlanTimeOfDay.midday.reminder, const ReminderTime(12, 30));
      expect(PlanTimeOfDay.evening.reminder, const ReminderTime(18, 30));
      expect(PlanTimeOfDay.bed.reminder, const ReminderTime(21, 30));
    });

    test('goal only suggests a best time: sleep → Before bed, focus → Morning', () {
      expect(PlanGenerator.suggestedTime(PlanGoal.sleep), PlanTimeOfDay.bed);
      expect(PlanGenerator.suggestedTime(PlanGoal.focus), PlanTimeOfDay.morning);
      for (final g in [PlanGoal.stress, PlanGoal.calmer, PlanGoal.reflection]) {
        expect(PlanGenerator.suggestedTime(g), isNull);
      }
    });

    test('sleep: newcomers start on Calm, others on 4-7-8, with rain', () {
      expect(gen(answers(goal: PlanGoal.sleep, experience: PlanExperience.newcomer)).day(0).activities.single.ref, 'calm');
      final some = gen(answers(goal: PlanGoal.sleep, minutes: 10));
      expect(some.day(0).activities.first.ref, '478');
      expect(some.day(0).activities.last.ref, isIn(['rain', 'night']));
    });

    test('experience sets the length: new shorter, regular the full time', () {
      for (final m in planMinuteOptions) {
        final n = PlanGenerator.budget(m, PlanExperience.newcomer);
        final s = PlanGenerator.budget(m, PlanExperience.some);
        final r = PlanGenerator.budget(m, PlanExperience.regular);
        expect(r, m);
        expect(n, lessThanOrEqualTo(s));
        expect(s, lessThanOrEqualTo(r));
      }
      expect(PlanGenerator.budget(10, PlanExperience.newcomer), 5);
      expect(gen(answers(minutes: 20, experience: PlanExperience.regular)).day(0).minutes, 20);
    });

    test('only what helps: sounds only → only sounds; guided only → audio even if long', () {
      final sounds = gen(answers(helps: {PlanHelp.sounds}, minutes: 10));
      expect(sounds.days.expand((d) => d.activities).map((a) => a.type), everyElement(ActivityType.sound));
      final guided = gen(answers(helps: {PlanHelp.guided}, minutes: 3));
      expect(guided.day(0).activities.single.type, ActivityType.audio);
      expect(guided.day(0).activities.single.ref, 'a-sunset-sit-spot', reason: 'shortest piece');
    });
  });

  group('rest days spread evenly', () {
    test('7 → every day, 5 → rest Thu + Sun, 3 → Mon Wed Fri', () {
      expect(PlanGenerator.activeWeekdays(7), {0, 1, 2, 3, 4, 5, 6});
      expect(PlanGenerator.activeWeekdays(5), {0, 1, 2, 4, 5});
      expect(PlanGenerator.activeWeekdays(3), {0, 2, 4});
    });

    test('no gap between plan days is longer than it needs to be', () {
      for (final n in planDayOptions) {
        final days = PlanGenerator.activeWeekdays(n).toList()..sort();
        for (var i = 0; i < days.length; i++) {
          final gap = (days[(i + 1) % days.length] - days[i] + 7) % 7;
          expect(gap == 0 ? 7 : gap, lessThanOrEqualTo((7 / n).ceil()), reason: '$n days: $days');
        }
      }
    });
  });

  group('completion rules', () {
    PracticeSession s(String type, String ref, int secs, [DateTime? at]) =>
        PracticeSession(type: type, pattern: ref, seconds: secs, date: at ?? thu);
    const calm = PlanActivity(type: ActivityType.breathing, ref: 'calm', minutes: 3, title: 'Calm breathing');
    const rain = PlanActivity(type: ActivityType.sound, ref: 'rain', minutes: 5, title: 'Rain');
    const night = PlanActivity(type: ActivityType.audio, ref: 'a-into-the-night', minutes: 25, title: 'Into the night');

    test('breathing: that pattern, that day, at least 30 s', () {
      expect(PlanProgress.isDone(calm, thu, [s('breathing', 'calm', 45)]), isTrue);
      expect(PlanProgress.isDone(calm, thu, [s('breathing', 'box', 180)]), isFalse);
      expect(PlanProgress.isDone(calm, thu, [s('breathing', 'calm', 20)]), isFalse);
      expect(PlanProgress.isDone(calm, thu, [s('breathing', 'calm', 180, thu.subtract(const Duration(days: 1)))]), isFalse);
    });

    test('sounds: at least the planned minutes that day, pauses allothu', () {
      expect(PlanProgress.isDone(rain, thu, [s('sound', 'rain', 240)]), isFalse);
      expect(PlanProgress.isDone(rain, thu, [s('sound', 'rain', 240), s('sound', 'rain', 60)]), isTrue);
      expect(PlanProgress.isDone(rain, thu, [s('sound', 'rain', 297)]), isTrue, reason: 'fade-out slack');
      expect(PlanProgress.isDone(rain, thu, [s('sound', 'ocean', 600)]), isFalse);
    });

    test('audio: saved only once played to 90%, then done', () {
      expect(PlanProgress.isDone(night, thu, []), isFalse);
      expect(PlanProgress.isDone(night, thu, [s('audio', 'a-into-the-night', 1500)]), isTrue);
    });

    test('week so far: any practice day counts, capped at plan days; misses just don\'t count', () {
      final plan = gen(answers(days: 3));
      final mon = DateTime(2026, 12, 7, 8);
      final tue = DateTime(2026, 12, 8, 8); // a rest day
      final lastWeek = DateTime(2026, 12, 3, 8);
      final log = [s('breathing', 'calm', 60, mon), s('sound', 'rain', 60, tue), s('breathing', 'calm', 60, lastWeek)];
      expect(PlanProgress.practicedThisWeek(thu, log), {0, 1});
      expect(PlanProgress.weekSoFar(plan, thu, log), (done: 2, planned: 3));
      final busy = [for (var d = 0; d < 7; d++) s('breathing', 'calm', 60, DateTime(2026, 12, 7 + d))];
      expect(PlanProgress.weekSoFar(plan, DateTime(2026, 12, 13, 20), busy), (done: 3, planned: 3));
    });
  });

  group('sessions are saved for completion', () {
    late ProviderContainer c;
    late FakeAudioBackend audio;
    late DateTime now;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      audio = FakeAudioBackend();
      now = thu;
      c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioBackendProvider.overrideWithValue(audio),
        clockProvider.overrideWithValue(() => now),
      ]);
      addTearDown(c.dispose);
    });

    test('sound listening time is saved when it stops', () async {
      final mixer = c.read(mixerProvider.notifier);
      await mixer.solo('rain');
      now = now.add(const Duration(minutes: 3));
      await mixer.pause();
      await mixer.play();
      now = now.add(const Duration(minutes: 2));
      await mixer.pause();
      final log = c.read(practiceSessionsProvider);
      expect([for (final x in log) (x.type, x.pattern, x.seconds)], [('sound', 'rain', 180), ('sound', 'rain', 120)]);
      const rain = PlanActivity(type: ActivityType.sound, ref: 'rain', minutes: 5, title: 'Rain');
      expect(PlanProgress.isDone(rain, now, log), isTrue);
    });

    test('Stan\'s audio counts once, at 90%', () async {
      final player = c.read(playerProvider.notifier);
      final post = mockAudioPosts.first;
      await player.play(Playable.audio(post));
      audio.emit(const VoiceStatus(playing: true, position: Duration(minutes: 8), duration: Duration(minutes: 10)));
      await Future<void>.delayed(Duration.zero);
      expect(c.read(practiceSessionsProvider), isEmpty);
      audio.emit(const VoiceStatus(playing: true, position: Duration(minutes: 9), duration: Duration(minutes: 10)));
      audio.emit(const VoiceStatus(completed: true, position: Duration(minutes: 10), duration: Duration(minutes: 10)));
      await Future<void>.delayed(Duration.zero); // the save is async
      final log = c.read(practiceSessionsProvider);
      expect(log.single.type, 'audio');
      expect(log.single.pattern, post.id);
    });
  });

  group('plan edits and reminders', () {
    late SharedPreferences prefs;
    late FakeReminders reminders;
    ProviderContainer container() {
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        planRemindersProvider.overrideWithValue(reminders),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      reminders = FakeReminders();
    });

    test('new posts from Stan join the plan; deleted ones are swapped for a sound', () async {
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        planRemindersProvider.overrideWithValue(reminders),
        currentRoleProvider.overrideWith((_) => UserRole.admin),
      ]);
      addTearDown(c.dispose);
      // Keep the plan listened to, as the screens do.
      c.listen(planProvider, (_, _) {});
      final admin = c.read(adminProvider.notifier);

      // A new short talk is offered by the plan straight away.
      final fresh = AudioPost(
        id: 'a-fresh',
        title: 'Two minutes',
        description: '',
        category: AudioCategory.meditation,
        coverAsset: null,
        durationSec: 60,
        publishedAt: DateTime(2026, 12, 1),
        audioAsset: 'assets/audio/x.m4a',
        isDraft: true,
      );
      await admin.saveAudio(fresh, publish: true);
      await c.read(planProvider.notifier).create(answers(
          goal: PlanGoal.reflection, experience: PlanExperience.newcomer, minutes: 5, helps: {PlanHelp.guided}));
      List<PlanActivity> all() => [for (final d in c.read(planProvider)!.days) ...d.activities];
      expect(all().where((x) => x.type == ActivityType.audio).map((x) => x.ref), contains('a-fresh'));

      // Deleted: every day that had it gets a sound of the same length,
      // and the fixed plan is saved.
      await admin.deleteAudio('a-fresh');
      await c.read(audioPostsProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(all().any((x) => x.ref == 'a-fresh'), isFalse);
      expect(all().where((x) => x.type == ActivityType.sound), isNotEmpty);
      expect(prefs.getString(PlanController.key), isNot(contains('a-fresh')));
    });

    test('swap, days on/off and reminder time persist', () async {
      final c = container();
      expect(c.read(planProvider), isNull);
      await c.read(planProvider.notifier).create(answers(minutes: 10));
      final ctrl = c.read(planProvider.notifier);
      const fire = PlanActivity(type: ActivityType.sound, ref: 'fire', minutes: 5, title: 'Fire');
      await ctrl.swap(2, 1, fire);
      await ctrl.setDayActive(3, true);
      await ctrl.setDayActive(0, false);
      await ctrl.setReminderTime(const ReminderTime(7, 15));

      final again = container().read(planProvider)!;
      expect(again.day(2).activities[1], fire);
      expect(again.day(3).active, isTrue);
      expect(again.day(0).active, isFalse);
      expect(again.activeDays, 5);
      expect(again.reminder, const ReminderTime(7, 15));
      expect(again.answers.goal, PlanGoal.stress);
    });

    test('reminders: permission only when turned on; one per plan day', () async {
      final c = container();
      final ctrl = c.read(planProvider.notifier);
      await ctrl.create(answers(goal: PlanGoal.sleep, minutes: 5, time: PlanTimeOfDay.bed));
      expect(reminders.permissionAsks, 0);
      expect(reminders.scheduled.last, isEmpty);

      expect(await ctrl.setReminders(true), isTrue);
      expect(reminders.permissionAsks, 1);
      expect(reminders.scheduled.last, [
        for (final w in [0, 1, 2, 4, 5])
          ReminderSlot(id: 700 + w, weekday: w, time: const ReminderTime(21, 30), body: 'Your 5 minutes of calm is ready'),
      ]);

      await ctrl.setDayActive(4, false);
      await ctrl.setReminderTime(const ReminderTime(22, 0));
      expect(reminders.scheduled.last.map((s) => s.weekday), [0, 1, 2, 5]);
      expect(reminders.scheduled.last.map((s) => s.time).toSet(), {const ReminderTime(22, 0)});

      await ctrl.setReminders(false);
      expect(reminders.scheduled.last, isEmpty);
    });

    test('reminders stay off if permission is refused', () async {
      reminders.allow = false;
      final c = container();
      final ctrl = c.read(planProvider.notifier);
      await ctrl.create(answers());
      expect(await ctrl.setReminders(true), isFalse);
      expect(c.read(planProvider)!.remindersOn, isFalse);
      expect(reminders.scheduled.last, isEmpty);
    });

    test('retaking the quiz keeps reminders on and reschedules', () async {
      final c = container();
      final ctrl = c.read(planProvider.notifier);
      await ctrl.create(answers());
      await ctrl.setReminders(true);
      // Focus, but the user picked Midday: the reminder follows their answer.
      await ctrl.create(answers(days: 3, goal: PlanGoal.focus, time: PlanTimeOfDay.midday));
      expect(c.read(planProvider)!.remindersOn, isTrue);
      expect(reminders.scheduled.last.map((s) => (s.weekday, s.time)),
          [(0, const ReminderTime(12, 30)), (2, const ReminderTime(12, 30)), (4, const ReminderTime(12, 30))]);
    });

    test('next reminder date: later today, or the next matching weekday', () {
      const t = ReminderTime(21, 30);
      expect(PlanReminderRules.next(thu, 3, t), DateTime(2026, 12, 10, 21, 30));
      expect(PlanReminderRules.next(DateTime(2026, 12, 10, 22), 3, t), DateTime(2026, 12, 17, 21, 30));
      expect(PlanReminderRules.next(thu, 0, t), DateTime(2026, 12, 14, 21, 30));
    });
  });

  group('screens', () {
    testWidgets('Home → Build your plan → quiz → My plan → Start breathing', (t) async {
      final reminders = FakeReminders();
      await pumpSignedInApp(t, overrides: [
        planRemindersProvider.overrideWithValue(reminders),
        clockProvider.overrideWithValue(() => thu),
      ]);
      Future<void> settle() async {
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
      }

      await t.tap(find.text('Build your plan'));
      await settle();
      expect(find.text('What would you like more of?'), findsOneWidget);
      await t.tap(find.text('Less stress'));
      await settle();
      await t.tap(find.text('Tried a bit'));
      await settle();
      await t.tap(find.text('5 minutes'));
      await settle();
      // Back keeps the answer.
      await t.tap(find.byTooltip('Back'));
      await settle();
      expect(find.text('How much time a day?'), findsOneWidget);
      await t.tap(find.text('Next'));
      await settle();
      await t.tap(find.text('Evening'));
      await settle();
      await t.tap(find.text('Breathing'));
      await t.tap(find.text('Nature sounds'));
      await t.pump();
      await t.tap(find.text('Next'));
      await settle();
      expect(find.text('How many days a week?'), findsOneWidget);
      await t.tap(find.text('Build my plan'));
      await settle();

      expect(find.text('Week so far: 0 of 5 days'), findsOneWidget);
      expect(find.text('Pick up anytime.'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      // Thursday is a rest day in a 5-day plan; its activity is still there.
      expect(find.text('A rest day. These are here if you feel like it.'), findsOneWidget);
      expect(find.text('Box breathing'), findsOneWidget);
      expect(reminders.permissionAsks, 0);

      await t.ensureVisible(find.text('Start'));
      await t.pump();
      await t.tap(find.text('Start'));
      await settle();
      expect(find.text('Get ready · 3'), findsOneWidget);
    });

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
    }

    /// Goal → experience → 5 minutes, landing on "When suits you best?".
    Future<void> toBestTime(WidgetTester t, String goal) async {
      await t.tap(find.text(goal));
      await settle(t);
      await t.tap(find.text('Tried a bit'));
      await settle(t);
      await t.tap(find.text('5 minutes'));
      await settle(t);
      expect(find.text('When suits you best?'), findsOneWidget);
    }

    /// From "Best time": Breathing helps, 5 days, build. Returns the plan.
    Future<Plan> finish(WidgetTester t) async {
      await t.tap(find.text('Breathing'));
      await t.pump();
      await t.tap(find.text('Next'));
      await settle(t);
      await t.tap(find.text('Build my plan'));
      await settle(t);
      // The saved plan, as the phone stores it.
      final raw = (await SharedPreferences.getInstance()).getString(PlanController.key)!;
      return Plan.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    }

    bool selected(WidgetTester t, String label) =>
        t.widget<PlanChoice>(find.widgetWithText(PlanChoice, label)).selected;

    testWidgets('Better sleep pre-selects Before bed; keeping it sets 9:30 pm', (t) async {
      await pumpSignedInApp(t, overrides: [planRemindersProvider.overrideWithValue(FakeReminders())]);
      await t.tap(find.text('Build your plan'));
      await settle(t);
      await toBestTime(t, 'Better sleep');
      expect(selected(t, 'Before bed'), isTrue);
      expect(selected(t, 'Morning'), isFalse);
      expect(find.text('Suggested for better sleep. Pick another if it suits you better.'), findsOneWidget);
      await t.tap(find.text('Next')); // keep the suggestion
      await settle(t);
      expect((await finish(t)).reminder, const ReminderTime(21, 30));
    });

    testWidgets('picking another best time wins over the suggestion', (t) async {
      await pumpSignedInApp(t, overrides: [planRemindersProvider.overrideWithValue(FakeReminders())]);
      await t.tap(find.text('Build your plan'));
      await settle(t);
      await toBestTime(t, 'Better sleep');
      await t.tap(find.text('Evening'));
      await settle(t);
      expect((await finish(t)).reminder, const ReminderTime(18, 30));
    });

    testWidgets('the suggestion follows a changed goal until the user picks a time', (t) async {
      await pumpSignedInApp(t, overrides: [planRemindersProvider.overrideWithValue(FakeReminders())]);
      await t.tap(find.text('Build your plan'));
      await settle(t);
      await toBestTime(t, 'Better sleep');
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip('Back'));
        await settle(t);
      }
      await toBestTime(t, 'Focus');
      expect(selected(t, 'Morning'), isTrue);
      expect(selected(t, 'Before bed'), isFalse);

      // A goal without a suggestion leaves the question unanswered.
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip('Back'));
        await settle(t);
      }
      await toBestTime(t, 'Less stress');
      expect(PlanTimeOfDay.values.map((x) => selected(t, x.label)), everyElement(isFalse));

      // Once picked, it sticks even if the goal changes.
      await t.tap(find.text('Midday'));
      await settle(t);
      for (var i = 0; i < 4; i++) {
        await t.tap(find.byTooltip('Back'));
        await settle(t);
      }
      await toBestTime(t, 'Better sleep');
      expect(selected(t, 'Midday'), isTrue);
      await t.tap(find.text('Next'));
      await settle(t);
      expect((await finish(t)).reminder, const ReminderTime(12, 30));
    });

    testWidgets('tapping a reminder opens My plan', (t) async {
      final reminders = FakeReminders();
      await pumpSignedInApp(t, overrides: [planRemindersProvider.overrideWithValue(reminders)]);
      reminders.tap();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('A week that fits you'), findsOneWidget);
      final c = ProviderScope.containerOf(t.element(find.byType(Navigator).first));
      expect(c.read(routerProvider).state.matchedLocation, Routes.plan);
    });
  });
}
