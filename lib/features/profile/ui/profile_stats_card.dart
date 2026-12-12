import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../breathing/data/practice_log.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../../progress/data/progress_stats.dart';

/// Real numbers from the session log: this week's minutes and days, all
/// sessions, episodes listened. Opens Progress.
class ProfileStatsCard extends ConsumerWidget {
  const ProfileStatsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(practiceSessionsProvider);
    final now = ref.watch(clockProvider)();
    final stats = [
      (ProgressStats.weekMinutes(log, now), 'min this week'),
      (ProgressStats.weekDays(log, now).length, 'days this week'),
      (ProgressStats.counts(log).total, 'sessions'),
      (ProgressStats.episodesFinished(log), 'episodes'),
    ];
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
      onTap: () => context.push(Routes.progress),
      child: Row(
        children: [
          for (final (value, label) in stats)
            Expanded(
              child: Semantics(
                label: '$value $label',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text('$value', style: AppText.display(size: 24)),
                    const SizedBox(height: 2),
                    Text(label, textAlign: TextAlign.center, style: AppText.sub(context, size: 11)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
