import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/frost.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/qualia_background.dart';
import '../state/player_controller.dart';
import 'player_art.dart';
import 'sleep_timer_sheet.dart';
import 'waveform_scrubber.dart';

/// Full player (design/mockups/qualia-screens.html → Player). Slides up from
/// the mini player; drag down to close.
class PlayerScreen extends ConsumerWidget {
  /// How far the controls panel overlaps the cover.
  static const _overlap = 44.0;

  const PlayerScreen({super.key, this.heroTag = HeroTags.player});

  /// The cover flies in from whatever opened the player.
  final Object heroTag;

  void _close(BuildContext context) {
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final ctrl = ref.read(playerProvider.notifier);
    final track = player.track;
    final c = context.colors;

    if (track == null) {
      // Stopped from the lock screen while open.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _close(context);
      });
      return const QualiaBackground(child: SizedBox.expand());
    }

    final status = player.status;
    final width = MediaQuery.sizeOf(context).width;
    final artSize = track.showBlob ? width * 0.45 : (width - 96).clamp(160.0, 320.0);

    return _DragToClose(
      onClose: () => _close(context),
      child: QualiaBackground(
        child: DecoratedBox(
          // Warm glow behind the art, as in the mockup.
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.16),
              radius: 0.75,
              colors: [
                c.accent.withValues(alpha: c.isDark ? 0.3 : 0.22),
                c.accent.withValues(alpha: 0),
              ],
            ),
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GlassIconButton(
                          icon: Icons.keyboard_arrow_down_rounded,
                          tooltip: 'Close player',
                          onPressed: () => _close(context),
                        ),
                        const Spacer(),
                        GlassIconButton(
                          icon: Icons.stop_rounded,
                          tooltip: 'Stop playing',
                          onPressed: () async {
                            _close(context);
                            await ctrl.close();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(track.subtitle, textAlign: TextAlign.center, style: AppText.sub(context)),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        track.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(size: 24),
                      ),
                    ),
                    // The cover sits a little low so the frosted controls
                    // overlap its bottom edge (painted after, so on top).
                    Expanded(
                      child: Transform.translate(
                        offset: const Offset(0, _overlap),
                        child: Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (track.showBlob) ...[
                                _Ring(size: artSize * 1.67, alpha: 0.12),
                                _Ring(size: artSize * 1.33, alpha: 0.2),
                              ],
                              PlayerArt(track: track, size: artSize, heroTag: heroTag, playing: status.playing),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Frost(
                      key: const ValueKey('player-controls'),
                      borderRadius: BorderRadius.circular(24),
                      sigma: 18,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      child: Column(
                        children: [
                          WaveformScrubber(
                            position: status.position,
                            duration: player.duration,
                            seed: track.key.hashCode,
                            onSeek: ctrl.seekTo,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _SkipButton(back: true, onPressed: () => ctrl.seekBy(-PlayerController.skip)),
                              const SizedBox(width: 26),
                              _PlayPauseButton(
                                playing: status.playing,
                                loading: status.loading,
                                onPressed: ctrl.toggle,
                              ),
                              const SizedBox(width: 26),
                              _SkipButton(back: false, onPressed: () => ctrl.seekBy(PlayerController.skip)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (track.allowSpeed) ...[
                                _SpeedPill(speed: status.speed, onTap: ctrl.cycleSpeed),
                                const SizedBox(width: 8),
                              ],
                              const SleepTimerPill(),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: context.colors.textSecondary.withValues(alpha: alpha)),
    ),
  );
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.playing, required this.loading, required this.onPressed});

  final bool playing;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: playing ? 'Pause' : 'Play',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: c.gold,
            boxShadow: [BoxShadow(color: c.accent.withValues(alpha: 0.5), blurRadius: 30)],
          ),
          child: loading
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
                )
              : AnimatedSwitcher(
                  duration: Motion.short,
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(playing),
                    size: 32,
                    color: c.onAccent,
                  ),
                ),
        ),
      ),
    );
  }
}

/// ↺ 15 / 15 ↻
class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.back, required this.onPressed});

  final bool back;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: back ? 'Back 15 seconds' : 'Forward 15 seconds',
      onPressed: onPressed,
      iconSize: 34,
      icon: Stack(
        alignment: Alignment.center,
        children: [
          Transform.flip(
            flipX: !back,
            child: Icon(Icons.replay_rounded, size: 34, color: c.textSecondary),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '15',
              style: AppText.body(size: 9, weight: FontWeight.w600, color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedPill extends StatelessWidget {
  const _SpeedPill({required this.speed, required this.onTap});

  final double speed;
  final VoidCallback onTap;

  static String label(double s) => '${s == s.roundToDouble() ? s.toInt() : s}x';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final changed = speed != 1;
    return Semantics(
      button: true,
      label: 'Playback speed ${label(speed)}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: c.glassFill,
            border: Border.all(color: changed ? c.highlightBorder : c.glassBorder),
          ),
          child: Text(
            label(speed),
            style: AppText.body(size: 12, weight: FontWeight.w500, color: changed ? c.accent : c.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Drag the page down to close it; short drags spring back.
class _DragToClose extends StatefulWidget {
  const _DragToClose({required this.child, required this.onClose});

  final Widget child;
  final VoidCallback onClose;

  @override
  State<_DragToClose> createState() => _DragToCloseState();
}

class _DragToCloseState extends State<_DragToClose> with SingleTickerProviderStateMixin {
  static const _closeDistance = 140.0;
  static const _closeVelocity = 800.0;

  late final AnimationController _back;
  double _offset = 0;
  double _from = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: Motion.short)
      ..addListener(() => setState(() => _offset = _from * (1 - Motion.curve.transform(_back.value))));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _end(DragEndDetails d) {
    if (_offset > _closeDistance || (d.primaryVelocity ?? 0) > _closeVelocity) {
      _closing = true;
      widget.onClose();
      return;
    }
    _from = _offset;
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return GestureDetector(
      onVerticalDragStart: (_) => _back.stop(),
      onVerticalDragUpdate: (d) {
        if (_closing) return;
        setState(() => _offset = (_offset + d.delta.dy).clamp(0.0, h));
      },
      onVerticalDragEnd: _end,
      child: Transform.translate(
        offset: Offset(0, _offset),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular((_offset / 4).clamp(0, 28))),
          child: widget.child,
        ),
      ),
    );
  }
}
