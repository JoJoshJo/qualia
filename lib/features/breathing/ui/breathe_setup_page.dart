import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_blob.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../meditate/data/meditate_catalog.dart';
import '../data/breathing_pattern.dart';
import '../state/breathing_setup.dart';

/// Breathe setup: pattern, length, background sound, haptics, chime.
class BreatheSetupPage extends ConsumerWidget {
  const BreatheSetupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(breathingSetupProvider);
    final ctrl = ref.read(breathingSetupProvider.notifier);
    final pattern = setup.pattern;
    final size = MediaQuery.sizeOf(context).width * 0.42;
    final minutes = pattern.fixedMinutes ?? setup.minutes;

    return DetailScaffold(
      bottomBar: GoldButton(
        label: 'Start · $minutes min',
        icon: Icons.play_arrow_rounded,
        expand: true,
        onPressed: () => context.push(Routes.breatheSession),
      ),
      header: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox.square(
          dimension: size,
          child: HeroCover(tag: HeroTags.breathe, clip: false, child: GoldBlob(size: size)),
        ),
      ),
      children: [
        Column(
          children: [
            Text('Breathe', style: AppText.display(size: 32)),
            const SizedBox(height: 6),
            Text(
              'Pick a rhythm. The blob breathes with you.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: context.colors.textSecondary),
            ),
          ],
        ),
        for (final p in BreathingPattern.all)
          _PatternCard(
            pattern: p,
            selected: p.id == setup.patternId,
            onTap: () => ctrl.update(setup.copyWith(patternId: p.id)),
          ),
        _Section(
          label: 'Length',
          child: pattern.fixedMinutes != null
              ? Text('${pattern.name} is always ${pattern.fixedMinutes} minute.',
                  style: AppText.sub(context, size: 13))
              : Wrap(
                  spacing: 8,
                  children: [
                    for (final m in breathingLengths)
                      QualiaPill(
                        label: '$m min',
                        active: m == setup.minutes,
                        onTap: () => ctrl.update(setup.copyWith(minutes: m)),
                      ),
                  ],
                ),
        ),
        _Section(
          label: 'Background sound',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              QualiaPill(
                label: 'None',
                active: setup.soundId == null,
                onTap: () => ctrl.update(setup.copyWith(soundId: () => null)),
              ),
              for (final s in MeditateCatalog.sounds)
                QualiaPill(
                  label: s.name,
                  active: setup.soundId == s.id,
                  onTap: () => ctrl.update(setup.copyWith(soundId: () => s.id)),
                ),
            ],
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              _Toggle(
                icon: Icons.vibration_rounded,
                label: 'Haptics',
                detail: 'A light tap at each change',
                value: setup.haptics,
                onChanged: (v) => ctrl.update(setup.copyWith(haptics: v)),
              ),
              Divider(height: 1, color: context.colors.glassBorder),
              _Toggle(
                icon: Icons.notifications_none_rounded,
                label: 'Soft chime',
                detail: 'A quiet bell at each change',
                value: setup.chime,
                onChanged: (v) => ctrl.update(setup.copyWith(chime: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PatternCard extends StatelessWidget {
  const _PatternCard({required this.pattern, required this.selected, required this.onTap});

  final BreathingPattern pattern;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        radius: 20,
        borderColor: selected ? c.highlightBorder : null,
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pattern.name, style: AppText.body(size: 15, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(pattern.goodFor, style: AppText.sub(context)),
                  if (pattern.caution != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 14, color: c.accent),
                        const SizedBox(width: 4),
                        Text(pattern.caution!, style: AppText.body(size: 12, color: c.accent)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(pattern.rhythm, style: AppText.display(size: 19, color: c.accent)),
                const SizedBox(height: 4),
                AnimatedOpacity(
                  duration: Motion.short,
                  opacity: selected ? 1 : 0,
                  child: Icon(Icons.check_circle_rounded, size: 18, color: c.accent),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [SectionLabel(label), child],
      );
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: c.accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppText.body(weight: FontWeight.w500)),
                  Text(detail, style: AppText.sub(context)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: c.accent,
              activeThumbColor: c.onAccent,
              inactiveTrackColor: c.track,
              inactiveThumbColor: c.textSecondary,
              trackOutlineColor: WidgetStatePropertyAll(c.glassBorder),
            ),
          ],
        ),
      ),
    );
  }
}
