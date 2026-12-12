import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../player/state/mixer_controller.dart';
import '../../player/ui/sleep_timer_sheet.dart';
import '../data/meditate_catalog.dart';
import 'sound_tiles.dart';

/// Toggle a sound in the mix; explains the limit when the mix is full.
Future<void> toggleInMix(BuildContext context, WidgetRef ref, String id) async {
  final result = await ref.read(mixerProvider.notifier).toggle(id);
  if (result == MixToggle.full && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('You can mix up to ${MixerController.maxSounds} sounds. Turn one off first.'),
      ));
  }
}

/// Sound tile for the mixer: tap to add or remove it.
class MixTile extends ConsumerWidget {
  const MixTile({super.key, required this.sound, required this.width, required this.height});

  final AmbientSound sound;
  final double width;
  final double height;

  static const _radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(mixerProvider.select((m) => m.contains(sound.id)));
    final c = context.colors;
    return Semantics(
      button: true,
      toggled: on,
      label: '${sound.name} sound',
      excludeSemantics: true,
      onTap: () => toggleInMix(context, ref, sound.id),
      child: GestureDetector(
        onTap: () => toggleInMix(context, ref, sound.id),
        child: AnimatedContainer(
          duration: Motion.short,
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: _radius,
            border: Border.all(color: on ? c.accent : Colors.transparent, width: 2),
            boxShadow: on ? [BoxShadow(color: c.goldShadow, blurRadius: 18)] : const [],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                SoundArt(sound: sound),
                const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.photoScrim)),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Text(
                    sound.name,
                    style: AppText.body(size: 14, weight: FontWeight.w600, color: AppColors.onPhoto),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: AnimatedScale(
                    duration: Motion.reduced(context) ? Duration.zero : Motion.short,
                    curve: Curves.easeOutBack,
                    scale: on ? 1 : 0,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: c.gold),
                      child: Icon(Icons.check_rounded, size: 17, color: c.onAccent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your mix": a volume slider per sound, play / pause and the timer.
class MixCard extends ConsumerWidget {
  const MixCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mix = ref.watch(mixerProvider);
    final ctrl = ref.read(mixerProvider.notifier);
    final c = context.colors;
    if (mix.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.tune_rounded, color: c.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tap up to ${MixerController.maxSounds} sounds to mix them. '
                'They keep playing under Stan\'s voice.',
                style: AppText.sub(context, size: 13),
              ),
            ),
          ],
        ),
      );
    }
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Text('Your mix', style: AppText.body(size: 15, weight: FontWeight.w500)),
                const Spacer(),
                Text('${mix.sounds.length} of ${MixerController.maxSounds}', style: AppText.sub(context)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final s in mix.sounds)
            Row(
              children: [
                ClipOval(child: SizedBox.square(dimension: 32, child: SoundArt(sound: s.sound))),
                const SizedBox(width: 10),
                SizedBox(width: 56, child: Text(s.sound.name, style: AppText.body(size: 13))),
                Expanded(
                  child: SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: c.accent,
                      inactiveTrackColor: c.track,
                      thumbColor: c.accent,
                      overlayColor: c.accent.withValues(alpha: 0.12),
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    ),
                    child: Slider(
                      value: s.volume,
                      semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                      label: '${s.sound.name} volume',
                      onChanged: (v) => ctrl.setVolume(s.sound.id, v),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove ${s.sound.name}',
                  onPressed: () => ctrl.remove(s.sound.id),
                  icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
                ),
              ],
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                _MixPlayButton(playing: mix.playing, onTap: ctrl.togglePlay),
                const SizedBox(width: 10),
                const SleepTimerPill(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MixPlayButton extends StatelessWidget {
  const _MixPlayButton({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: playing ? 'Pause mix' : 'Play mix',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: c.gold),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18, color: c.onAccent),
              const SizedBox(width: 4),
              Text(
                playing ? 'Pause' : 'Play',
                style: AppText.body(size: 12, weight: FontWeight.w600, color: c.onAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
