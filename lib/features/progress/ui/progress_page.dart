import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../breathing/data/practice_log.dart';
import '../../journal/state/journal_controller.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/progress_stats.dart';

/// Profile → Progress. Gentle: what you did, never what you missed.
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final log = ref.watch(practiceSessionsProvider);
    final now = ref.watch(clockProvider)();
    final week = ProgressStats.thisWeek(log, now);
    final days = ProgressStats.weekDays(log, now);
    final weekCounts = ProgressStats.counts(week);
    final all = ProgressStats.counts(log);
    final entries = ref.watch(journalProvider.select((l) => l.length));

    return DetailScaffold(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progress', style: AppText.body(size: 12, color: c.accent)),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text('Your practice', style: AppText.display(size: 34))),
          ],
        ),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This week', style: AppText.sub(context, size: 13)),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${ProgressStats.weekMinutes(log, now)}', style: AppText.display(size: 44)),
                  const SizedBox(width: 6),
                  Text('minutes', style: AppText.body(size: 15, color: c.textSecondary)),
                ],
              ),
              Text(ProgressStats.weekLine(days.length), style: AppText.body(size: 15)),
              const SizedBox(height: 16),
              WeekDots(practiced: days, today: now.weekday - 1),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: _Stat(value: weekCounts.breathing, label: 'Breathing')),
                  Expanded(child: _Stat(value: weekCounts.sounds, label: 'Sounds')),
                  Expanded(child: _Stat(value: weekCounts.audio, label: 'Stan\'s audio')),
                ],
              ),
            ],
          ),
        ),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Last 4 weeks', style: AppText.sub(context, size: 13)),
              const SizedBox(height: 4),
              Text('Minutes each day', style: AppText.body(size: 15, weight: FontWeight.w500)),
              const SizedBox(height: 16),
              MinutesChart(days: ProgressStats.daily(log, now)),
            ],
          ),
        ),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('All time', style: AppText.sub(context, size: 13)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _Stat(value: ProgressStats.minutesIn(log), label: 'Minutes')),
                  Expanded(child: _Stat(value: all.total, label: 'Sessions')),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _Stat(value: ProgressStats.episodesFinished(log), label: 'Episodes')),
                  Expanded(child: _Stat(value: entries, label: 'Journal entries')),
                ],
              ),
            ],
          ),
        ),
        Text(
          'Episodes count once you\'ve heard 90%. Practice counts on the day you finish it.',
          style: AppText.sub(context, size: 12),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: AppText.display(size: 26)),
            Text(label, style: AppText.sub(context, size: 12)),
          ],
        ),
      );
}

/// Monday to Sunday; gold where something was practiced.
class WeekDots extends StatelessWidget {
  const WeekDots({super.key, required this.practiced, required this.today});

  /// 0 = Monday.
  final Set<int> practiced;
  final int today;

  static const _names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Semantics(
            label: '${_names[i]}${practiced.contains(i) ? ', practiced' : ''}',
            excludeSemantics: true,
            child: Column(
              children: [
                Container(
                  key: ValueKey('day-$i-${practiced.contains(i) ? 'on' : 'off'}'),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: practiced.contains(i) ? c.gold : null,
                    color: practiced.contains(i) ? null : c.track,
                    border: i == today ? Border.all(color: c.highlightBorder, width: 1.5) : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(_names[i][0], style: AppText.sub(context, size: 11)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bars of minutes per day: navy (light) / mist (dark), today in gold.
class MinutesChart extends StatelessWidget {
  const MinutesChart({super.key, required this.days});

  final List<({DateTime day, int minutes})> days;

  static const height = 120.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final most = days.fold(0, (m, d) => d.minutes > m ? d.minutes : m);
    final total = days.fold(0, (m, d) => m + d.minutes);
    final bar = c.isDark ? AppColors.mist.withValues(alpha: 0.55) : AppColors.navy.withValues(alpha: 0.8);
    return Semantics(
      label: '$total minutes in the last 4 weeks${most > 0 ? ', most in a day $most' : ''}',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, d) in days.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Container(
                        height: d.minutes == 0 ? 3 : 6 + (height - 6) * d.minutes / most,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: i == days.length - 1 && d.minutes > 0 ? c.gold : null,
                          color: i == days.length - 1
                              ? (d.minutes > 0 ? null : c.highlightBorder)
                              : (d.minutes == 0 ? c.track : bar),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('4 weeks ago', style: AppText.sub(context, size: 11)),
              const Spacer(),
              Text('Today', style: AppText.body(size: 11, color: c.accent)),
            ],
          ),
        ],
      ),
    );
  }
}
