import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../breathing/data/practice_log.dart';
import '../../meditate/ui/menu_bubble.dart';
import '../../player/state/sleep_timer_controller.dart';
import '../data/plan_progress.dart';
import '../state/plan_controller.dart';
import 'plan_widgets.dart';

/// Home, top: today's plan once there is one, else "Build your plan".
class TodayPlanCard extends ConsumerWidget {
  const TodayPlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    if (plan == null) return const BuildPlanCard();

    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final log = ref.watch(practiceSessionsProvider);
    final day = plan.dayOf(now);
    final next = day.active
        ? day.activities.where((a) => !PlanProgress.isDone(a, now, log)).firstOrNull
        : null;
    final allDone = day.active && next == null;

    final (line, detail) = !day.active
        ? ('Rest day', 'Pick up anytime.')
        : allDone
            ? ('Done for today', 'Lovely. See you tomorrow.')
            : (day.activities.map((a) => a.title).join(' + '), '${day.minutes} min');

    return GlassCard(
      onTap: () => context.push(Routes.plan),
      child: Row(
        children: [
          const MenuBubble(icon: Icons.event_note_rounded, heroTag: HeroTags.menuPlan, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Today\'s plan', style: AppText.body(size: 12, color: c.accent)),
                const SizedBox(height: 3),
                Text(line, style: AppText.body(size: 15, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(detail, style: AppText.sub(context)),
              ],
            ),
          ),
          if (next != null)
            StartChip(label: 'Start ${next.title}', onTap: () => startActivity(context, ref, next))
          else if (allDone)
            const DoneChip()
          else
            Icon(Icons.arrow_forward_rounded, color: c.accent),
        ],
      ),
    );
  }
}
