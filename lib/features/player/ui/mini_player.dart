import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/frost.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../meditate/ui/sound_tiles.dart';
import '../state/mixer_controller.dart';
import '../state/player_controller.dart';
import 'player_art.dart';

/// Sits above the tab bar while something is loaded: the voice track if
/// there is one, otherwise the sound mix. Tap to open; swipe sideways to stop.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  static const height = 60.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final mix = ref.watch(mixerProvider);
    final track = player.track;

    final Widget? bar;
    if (track != null) {
      bar = _Bar(
        key: const ValueKey('voice'),
        art: PlayerArt(
          track: track,
          size: 40,
          radius: 10,
          heroTag: HeroTags.player,
          playing: player.status.playing,
        ),
        title: track.title,
        subtitle: mix.isEmpty || !mix.playing ? track.subtitle : 'With ${mix.title}',
        playing: player.status.playing,
        progress: player.progress,
        onToggle: ref.read(playerProvider.notifier).toggle,
        onOpen: () => context.push(Routes.player),
        onDismiss: ref.read(playerProvider.notifier).close,
      );
    } else if (!mix.isEmpty) {
      final first = mix.sounds.first.sound;
      bar = _Bar(
        key: const ValueKey('mix'),
        art: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(dimension: 40, child: SoundArt(sound: first)),
        ),
        title: mix.title,
        subtitle: 'Sounds',
        playing: mix.playing,
        onToggle: ref.read(mixerProvider.notifier).togglePlay,
        onOpen: () => context.push(Routes.sounds),
        onDismiss: ref.read(mixerProvider.notifier).clear,
      );
    } else {
      bar = null;
    }

    return AnimatedSize(
      duration: Motion.medium,
      curve: Motion.curve,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: Motion.short,
        child: bar ?? const SizedBox(width: double.infinity),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    super.key,
    required this.art,
    required this.title,
    required this.subtitle,
    required this.playing,
    required this.onToggle,
    required this.onOpen,
    required this.onDismiss,
    this.progress,
  });

  final Widget art;
  final String title;
  final String subtitle;
  final bool playing;
  final double? progress;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = BorderRadius.circular(20);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Dismissible(
        key: ValueKey('mini-$title'),
        onDismissed: (_) => onDismiss(),
        child: Semantics(
          button: true,
          label: 'Now playing: $title. Open player',
          onTap: onOpen,
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: shape, boxShadow: c.glassShadow),
            child: ClipRRect(
              borderRadius: shape,
              child: BlurIf(
                sigma: 18,
                child: Material(
                  type: MaterialType.transparency,
                  child: Ink(
                    height: MiniPlayer.height,
                    decoration: BoxDecoration(
                      gradient: Glass.blurs(context) ? c.glass : null,
                      color: Glass.blurs(context) ? c.navTint : c.frostSolid,
                      borderRadius: shape,
                      border: Border.all(color: c.glassBorder),
                    ),
                    child: InkWell(
                      onTap: onOpen,
                      borderRadius: shape,
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
                            child: Row(
                              children: [
                                art,
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ExcludeSemantics(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.body(size: 14, weight: FontWeight.w500),
                                        ),
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.sub(context, size: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: playing ? 'Pause' : 'Play',
                                  onPressed: onToggle,
                                  icon: Icon(
                                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    color: c.accent,
                                    size: 30,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (progress != null)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 0,
                              child: ExcludeSemantics(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(1),
                                  child: SizedBox(
                                    height: 2,
                                    child: Stack(
                                      children: [
                                        ColoredBox(color: c.track, child: const SizedBox.expand()),
                                        FractionallySizedBox(
                                          widthFactor: progress,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(gradient: c.goldProgress),
                                            child: const SizedBox.expand(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
