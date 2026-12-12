import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/frosted_sheet.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../data/sleep_timer.dart';
import '../state/player_controller.dart';
import '../state/sleep_timer_controller.dart';

/// Pick a sleep timer. "End of track" only when a voice track is loaded.
Future<void> showSleepTimerSheet(BuildContext context) {
  return showFrostedSheet<void>(
    context: context,
    useRootNavigator: true,
    builder: (context) => const _SleepTimerSheet(),
  );
}

class _SleepTimerSheet extends ConsumerWidget {
  const _SleepTimerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final hasTrack = ref.watch(playerProvider.select((p) => p.track != null));
    final ctrl = ref.read(sleepTimerProvider.notifier);
    void pick(VoidCallback f) {
      f();
      Navigator.pop(context);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sleep timer', style: AppText.display(size: 24)),
            const SizedBox(height: 4),
            Text('Everything fades out over the last 10 seconds.', style: AppText.sub(context, size: 13)),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                QualiaPill(label: 'Off', active: !timer.active, onTap: () => pick(ctrl.cancel)),
                for (final o in SleepTimerChoice.options)
                  if (!o.endOfTrack || hasTrack)
                    QualiaPill(
                      label: o.label,
                      active: o.endOfTrack && timer.endOfTrack,
                      onTap: () => pick(() => ctrl.set(o)),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill showing the timer: "Sleep" or the time left ("14:32").
class SleepTimerPill extends ConsumerStatefulWidget {
  const SleepTimerPill({super.key});

  @override
  ConsumerState<SleepTimerPill> createState() => _SleepTimerPillState();
}

class _SleepTimerPillState extends ConsumerState<SleepTimerPill> {
  // Ticks the countdown once a second.
  late final Timer _tick = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted && ref.read(sleepTimerProvider).active) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(sleepTimerProvider);
    final left = ref.read(sleepTimerProvider.notifier).remaining();
    final label = !timer.active
        ? 'Sleep timer'
        : timer.endOfTrack
            ? 'End of track'
            : 'Sleep ${Format.clock(left ?? Duration.zero)}';
    final c = context.colors;
    return Semantics(
      button: true,
      label: timer.active ? 'Sleep timer, $label' : 'Sleep timer, off',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showSleepTimerSheet(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: c.glassFill,
            border: Border.all(color: timer.active ? c.highlightBorder : c.glassBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bedtime_outlined, size: 15, color: timer.active ? c.accent : c.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body(size: 12, color: timer.active ? c.accent : c.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
