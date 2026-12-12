import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/frosted_sheet.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../breathing/data/practice_log.dart';
import '../../meditate/ui/menu_bubble.dart';
import '../../player/state/sleep_timer_controller.dart';
import '../data/plan_generator.dart';
import '../data/plan_models.dart';
import '../data/plan_progress.dart';
import '../../audio/data/audio_repository.dart';
import '../state/plan_controller.dart';
import 'plan_widgets.dart';

/// My plan: this week, today's activities (Start / Done), and edits.
/// Gentle: missed days are just not ticked, there's no streak to lose.
class MyPlanPage extends ConsumerStatefulWidget {
  const MyPlanPage({super.key});

  @override
  ConsumerState<MyPlanPage> createState() => _MyPlanPageState();
}

class _MyPlanPageState extends ConsumerState<MyPlanPage> {
  /// The day shown below the week row; today unless another is tapped.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(planProvider);
    final now = ref.watch(clockProvider)();
    final header = const MenuBubble(icon: Icons.event_note_rounded, heroTag: HeroTags.menuPlan, size: 110);

    if (plan == null) {
      return DetailScaffold(
        header: header,
        children: [
          const _Title(eyebrow: 'My plan', title: 'A week that fits you'),
          Text(
            'Answer six quick questions and get a gentle week of breathing, sounds '
            'and Stan\'s meditations. Change anything, any time.',
            style: AppText.body(size: 15, color: context.colors.textSecondary).copyWith(height: 1.55),
          ),
          const BuildPlanCard(returnToPlan: true),
        ],
      );
    }

    final today = weekdayOf(now);
    final selected = _selected ?? today;
    final day = plan.day(selected);
    final monday = weekStart(now);
    final date = DateTime(monday.year, monday.month, monday.day + selected);
    final log = ref.watch(practiceSessionsProvider);
    final week = PlanProgress.weekSoFar(plan, now, log);
    final a = plan.answers;

    return DetailScaffold(
      header: header,
      children: [
        _Title(
          eyebrow: 'My plan',
          title: a.goal.label,
          detail: '${plan.activeDays} days a week · about ${PlanGenerator.budget(a.minutes, a.experience)} min a day',
        ),
        _WeekCard(
          plan: plan,
          today: today,
          selected: selected,
          practiced: PlanProgress.practicedThisWeek(now, log),
          done: week.done,
          planned: week.planned,
          onSelect: (w) => setState(() => _selected = w),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(selected == today ? 'Today' : _weekdayName(selected)),
            if (!day.active)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'A rest day. These are here if you feel like it.',
                  style: AppText.sub(context, size: 13),
                ),
              ),
            for (final (i, act) in day.activities.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Opacity(
                  opacity: day.active ? 1 : 0.75,
                  child: ActivityRow(
                    activity: act,
                    day: date,
                    onSwap: () => _swap(plan, selected, i, act),
                  ),
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Plan days'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in plan.days)
                  QualiaPill(
                    label: weekdayShort[d.weekday],
                    active: d.active,
                    onTap: () => ref.read(planProvider.notifier).setDayActive(d.weekday, !d.active),
                  ),
              ],
            ),
          ],
        ),
        ReminderCard(plan: plan),
        Center(
          child: TextButton.icon(
            onPressed: () => context.push(Routes.planQuiz, extra: true),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retake the quiz'),
          ),
        ),
      ],
    );
  }

  static String _weekdayName(int w) =>
      const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][w];

  Future<void> _swap(Plan plan, int weekday, int index, PlanActivity current) async {
    final options = PlanGenerator.swapOptions(current, audio: await ref.read(audioPostsProvider.future));
    if (!mounted) return;
    final picked = await showFrostedSheet<PlanActivity>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _SwapSheet(current: current, options: options),
    );
    if (picked != null) await ref.read(planProvider.notifier).swap(weekday, index, picked);
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.eyebrow, required this.title, this.detail});

  final String eyebrow;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: AppText.body(size: 12, color: context.colors.accent)),
          const SizedBox(height: 4),
          Text(title, style: AppText.display(size: 32)),
          if (detail != null) ...[
            const SizedBox(height: 4),
            Text(detail!, style: AppText.sub(context)),
          ],
        ],
      );
}

/// Mon–Sun with today highlighted and practiced days ticked in gold.
class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.plan,
    required this.today,
    required this.selected,
    required this.practiced,
    required this.done,
    required this.planned,
    required this.onSelect,
  });

  final Plan plan;
  final int today;
  final int selected;
  final Set<int> practiced;
  final int done;
  final int planned;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in plan.days)
                _DayDot(
                  weekday: d.weekday,
                  active: d.active,
                  today: d.weekday == today,
                  selected: d.weekday == selected,
                  done: practiced.contains(d.weekday),
                  onTap: () => onSelect(d.weekday),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Week so far: $done of $planned days', style: AppText.body(size: 15, weight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(
            done >= planned ? 'That\'s your week. Lovely.' : 'Pick up anytime.',
            style: AppText.body(size: 13, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.weekday,
    required this.active,
    required this.today,
    required this.selected,
    required this.done,
    required this.onTap,
  });

  final int weekday;
  final bool active;
  final bool today;
  final bool selected;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][weekday];
    final status = [
      if (today) 'today',
      done ? 'practiced' : (active ? 'plan day' : 'rest day'),
    ].join(', ');
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $status',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            Text(
              weekdayLetter[weekday],
              style: AppText.body(
                size: 12,
                weight: today ? FontWeight.w600 : FontWeight.w400,
                color: today ? c.accent : c.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: Motion.short,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: done ? c.gold : null,
                color: done ? null : (selected ? c.glassFill : Colors.transparent),
                border: Border.all(
                  color: done
                      ? Colors.transparent
                      : today
                          ? c.accent
                          : (active ? c.glassBorder : c.glassBorder.withValues(alpha: 0.4)),
                  width: today ? 1.6 : 1,
                ),
              ),
              child: done
                  ? Icon(Icons.check_rounded, size: 18, color: c.onAccent)
                  : Center(
                      child: active
                          ? Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: c.textSecondary),
                            )
                          : Text('–', style: AppText.body(size: 12, color: c.textSubtle)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plan reminders: on/off and time. Also on Profile → Notifications.
class ReminderCard extends ConsumerWidget {
  const ReminderCard({super.key, required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final ctrl = ref.read(planProvider.notifier);
    final time = TimeOfDay(hour: plan.reminder.hour, minute: plan.reminder.minute).format(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Icon(Icons.notifications_none_rounded, color: c.accent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Daily reminder', style: AppText.body(weight: FontWeight.w500)),
                      Text('On plan days', style: AppText.sub(context)),
                    ],
                  ),
                ),
                Switch(
                  value: plan.remindersOn,
                  activeTrackColor: c.accent,
                  activeThumbColor: c.onAccent,
                  inactiveTrackColor: c.track,
                  inactiveThumbColor: c.textSecondary,
                  trackOutlineColor: WidgetStatePropertyAll(c.glassBorder),
                  onChanged: (on) async {
                    final ok = await ctrl.setReminders(on);
                    if (on && !ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Notifications are off for Qualia. You can allow them in Settings.'),
                      ));
                    }
                  },
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.glassBorder),
          Semantics(
            button: true,
            child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: plan.reminder.hour, minute: plan.reminder.minute),
                helpText: 'Reminder time',
              );
              if (picked != null) await ctrl.setReminderTime(ReminderTime(picked.hour, picked.minute));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, color: c.accent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Reminder time', style: AppText.body(weight: FontWeight.w500))),
                  Text(time, style: AppText.body(size: 15, color: c.accent)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// Pick anything to do instead: patterns, sounds and Stan's audio.
class _SwapSheet extends StatelessWidget {
  const _SwapSheet({required this.current, required this.options});

  final PlanActivity current;
  final List<PlanActivity> options;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Swap ${current.title}', style: AppText.display(size: 24)),
            const SizedBox(height: 4),
            Text('Pick something else for this day.', style: AppText.sub(context)),
            for (final type in ActivityType.values) ...[
              const SizedBox(height: 18),
              SectionLabel(type.label),
              for (final o in options.where((o) => o.type == type))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(activityIcon(o.type), color: c.accent),
                  title: Text(o.title, style: AppText.body(size: 15)),
                  subtitle: Text('${o.minutes} min', style: AppText.sub(context)),
                  onTap: () => Navigator.of(context).pop(o),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
