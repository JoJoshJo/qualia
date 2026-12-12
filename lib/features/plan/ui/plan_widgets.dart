import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/frost.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../breathing/data/practice_log.dart';
import '../../breathing/state/breathing_setup.dart';
import '../../player/data/playable.dart';
import '../../player/data/sleep_timer.dart';
import '../../player/state/mixer_controller.dart';
import '../../player/state/player_controller.dart';
import '../../player/state/sleep_timer_controller.dart';
import '../data/plan_models.dart';
import '../data/plan_progress.dart';
import '../../audio/data/audio_repository.dart';

/// Gold circle with the plan icon; flies between the entry card and the quiz.
class PlanBadge extends StatelessWidget {
  const PlanBadge({super.key, required this.heroTag, this.size = 48});

  final Object heroTag;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.square(
      dimension: size,
      child: HeroCover(
        tag: heroTag,
        shape: BoxShape.circle,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: c.gold),
          child: Icon(Icons.event_note_rounded, color: c.onAccent, size: size * 0.46),
        ),
      ),
    );
  }
}

/// A quiz answer: glass, or gold when selected.
class PlanChoice extends StatelessWidget {
  const PlanChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.multi = false,
  });

  final String label;
  final bool selected;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(20);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: !multi,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.short,
          curve: Motion.curve,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: shape,
            // Frosted look over the quiz's blurred photo. The photo is
            // already soft, so no backdrop blur is needed here.
            gradient: selected ? c.gold : null,
            color: selected ? null : (Glass.blurs(context) ? c.frost : c.frostSolid),
            border: Border.all(color: selected ? Colors.transparent : c.glassBorder),
            boxShadow: selected ? [BoxShadow(color: c.goldShadow, blurRadius: 18, offset: const Offset(0, 6))] : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.body(
                    size: 16,
                    weight: FontWeight.w500,
                    color: selected ? c.onAccent : c.text,
                  ),
                ),
              ),
              AnimatedOpacity(
                duration: Motion.short,
                opacity: selected ? 1 : (multi ? 0.35 : 0),
                child: Icon(
                  multi && !selected ? Icons.circle_outlined : Icons.check_circle_rounded,
                  size: 22,
                  color: selected ? c.onAccent : c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Build your plan" entry card (Home and My plan, until a plan exists).
class BuildPlanCard extends StatelessWidget {
  const BuildPlanCard({super.key, this.returnToPlan = false});

  final bool returnToPlan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassCard(
      borderColor: c.highlightBorder,
      onTap: () => context.push(Routes.planQuiz, extra: returnToPlan),
      child: Row(
        children: [
          const PlanBadge(heroTag: HeroTags.planCard),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Build your plan', style: AppText.body(size: 16, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text('Six quick questions, one gentle week.', style: AppText.sub(context)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: c.accent),
        ],
      ),
    );
  }
}

IconData activityIcon(ActivityType t) => switch (t) {
      ActivityType.breathing => Icons.air_rounded,
      ActivityType.sound => Icons.graphic_eq_rounded,
      ActivityType.audio => Icons.headphones_rounded,
    };

/// "5 min · Breathing".
String activityDetail(PlanActivity a) => '${a.minutes} min · ${a.type.label}';

/// Starts an activity straight away: the breathing session, a timed sound
/// (mixer + sleep timer for the planned minutes), or the player.
Future<void> startActivity(BuildContext context, WidgetRef ref, PlanActivity a) async {
  switch (a.type) {
    case ActivityType.breathing:
      final setup = ref.read(breathingSetupProvider.notifier);
      setup.update(ref.read(breathingSetupProvider).copyWith(patternId: a.ref, minutes: a.minutes));
      await context.push(Routes.breatheSession);
    case ActivityType.sound:
      final mixer = ref.read(mixerProvider.notifier);
      final timer = ref.read(sleepTimerProvider.notifier);
      final push = context.push(Routes.sound(a.ref));
      await mixer.solo(a.ref);
      timer.set(SleepTimerChoice.minutes(a.minutes));
      await push;
    case ActivityType.audio:
      final post = (await ref.read(audioPostsProvider.future)).where((p) => p.id == a.ref).firstOrNull;
      if (post == null || !context.mounted) return;
      final push = context.push(Routes.player);
      await ref.read(playerProvider.notifier).play(Playable.audio(post));
      await push;
  }
}

/// Glass row for a plan activity: Start, or a gold "Done".
class ActivityRow extends ConsumerWidget {
  const ActivityRow({super.key, required this.activity, required this.day, this.onSwap});

  final PlanActivity activity;
  final DateTime day;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final done = PlanProgress.isDone(activity, day, ref.watch(practiceSessionsProvider));
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      radius: 20,
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.glassFill, border: Border.all(color: c.glassBorder)),
              child: Icon(activityIcon(activity.type), color: c.accent, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activity.title, style: AppText.body(size: 15, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(activityDetail(activity), style: AppText.sub(context)),
              ],
            ),
          ),
          if (onSwap != null)
            IconButton(
              tooltip: 'Swap ${activity.title}',
              onPressed: onSwap,
              icon: Icon(Icons.swap_horiz_rounded, color: c.textSecondary, size: 20),
            ),
          if (done)
            Semantics(
              label: '${activity.title} done',
              excludeSemantics: true,
              child: const DoneChip(),
            )
          else
            StartChip(label: 'Start ${activity.title}', onTap: () => startActivity(context, ref, activity)),
        ],
      ),
    );
  }
}

class StartChip extends StatelessWidget {
  const StartChip({super.key, required this.label, required this.onTap});

  /// Screen reader label, e.g. "Start Calm breathing".
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: c.gold,
            boxShadow: [BoxShadow(color: c.goldShadow, blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded, size: 16, color: c.onAccent),
              const SizedBox(width: 4),
              Text('Start', style: AppText.body(size: 13, weight: FontWeight.w600, color: c.onAccent)),
            ],
          ),
        ),
      ),
    );
  }
}

class DoneChip extends StatelessWidget {
  const DoneChip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 18, color: c.accent),
          const SizedBox(width: 4),
          Text('Done', style: AppText.body(size: 13, weight: FontWeight.w600, color: c.accent)),
        ],
      ),
    );
  }
}
