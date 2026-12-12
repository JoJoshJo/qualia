import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../plan/state/plan_controller.dart';
import '../../plan/ui/my_plan_page.dart';

/// Profile → Notifications: the plan reminder (on/off, time).
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planProvider);
    return DetailScaffold(
      children: [
        Text('Notifications', style: AppText.display(size: 34)),
        if (plan != null)
          ReminderCard(plan: plan)
        else
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily reminder', style: AppText.body(weight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  'Reminders follow your personal plan. Make one and pick a time that suits you.',
                  style: AppText.sub(context, size: 14),
                ),
                const SizedBox(height: 14),
                GoldButton(label: 'Make my plan', onPressed: () => context.push(Routes.planQuiz)),
              ],
            ),
          ),
        const ComingSoonNote('New episode and book club notifications come with the app\'s server.'),
      ],
    );
  }
}
