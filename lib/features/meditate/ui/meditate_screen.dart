import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/gold_blob.dart';
import '../../../core/widgets/layout.dart';
import '../../audio/data/audio_repository.dart';
import '../../audio/ui/audio_tiles.dart';
import '../data/meditate_catalog.dart';
import 'menu_bubble.dart';
import 'sound_tiles.dart';

/// Meditate tab: Calm-style bubble menu, sounds, and Stan's audio.
class MeditateScreen extends ConsumerWidget {
  const MeditateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(audioPostsProvider);
    return TabScrollView(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Meditate', style: AppText.sub(context)),
            const SizedBox(height: 4),
            Text('Breathe, listen,\nrest.', style: AppText.display()),
          ],
        ),
        const _BubbleMenu(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(
              'Sounds',
              trailing: _SeeAll(onTap: () => context.push(Routes.sounds)),
            ),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: MeditateCatalog.sounds.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => SoundTile(sound: MeditateCatalog.sounds[i]),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(
              'From Stan',
              trailing: _SeeAll(onTap: () => context.push(Routes.stanAudio)),
            ),
            AsyncSlot(
              value: posts,
              height: 160,
              builder: (posts) => Column(
                children: [
                  for (final p in posts.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AudioRow(post: p),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(48, 32),
        ),
        child: Text('See all', style: AppText.body(size: 13, color: context.colors.accent)),
      );
}

/// Four floating bubbles: Breathe (gold), Sounds, Stan's meditations, My plan.
class _BubbleMenu extends StatefulWidget {
  const _BubbleMenu();

  @override
  State<_BubbleMenu> createState() => _BubbleMenuState();
}

class _BubbleMenuState extends State<_BubbleMenu> with SingleTickerProviderStateMixin {
  // 210 s = a whole number of every bubble's 5, 6 and 7 s loops, so the
  // drift never jumps when the controller wraps.
  static const _loop = 210.0;
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 210),
  );

  // Each bubble's own drift loop (s), per DESIGN: ±8 px over 5–7 s.
  static const _periods = [(6.0, 7.0), (5.0, 7.0), (7.0, 6.0), (6.0, 5.0)];
  static const _amplitude = 8.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _float
        ..stop()
        ..value = 0;
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  // Laid out on a 350-wide design grid: (left, top, diameter).
  static const _slots = [
    (18.0, 16.0, 140.0), // Breathe
    (214.0, 4.0, 106.0), // Sounds
    (192.0, 132.0, 122.0), // Stan's meditations
    (52.0, 188.0, 94.0), // My plan
  ];

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return LayoutBuilder(
      builder: (context, c) {
        final k = c.maxWidth / 350;
        Offset drift(int i) {
          if (reduced) return Offset.zero;
          final s = _float.value * _loop;
          final (px, py) = _periods[i];
          return Offset(
                math.sin(2 * math.pi * s / px + i),
                math.cos(2 * math.pi * s / py + i * 1.7),
              ) *
              _amplitude;
        }

        final items = <Widget>[
          _Bubble(
            label: 'Breathe',
            onTap: () => context.push(Routes.breathe),
            labelOnGold: true,
            child: HeroCover(
              tag: HeroTags.breathe,
              clip: false,
              child: GoldBlob(size: _slots[0].$3 * k),
            ),
          ),
          _Bubble(
            label: 'Sounds',
            onTap: () => context.push(Routes.sounds),
            child: const MenuBubble(
              icon: Icons.graphic_eq_rounded,
              heroTag: HeroTags.menuSounds,
              label: 'Sounds',
            ),
          ),
          _Bubble(
            label: 'Stan\'s\nmeditations',
            onTap: () => context.push(Routes.stanAudio),
            child: const MenuBubble(
              icon: Icons.headphones_rounded,
              heroTag: HeroTags.menuStan,
              label: 'Stan\'s\nmeditations',
            ),
          ),
          _Bubble(
            label: 'My plan',
            onTap: () => context.push(Routes.plan),
            child: const MenuBubble(
              icon: Icons.event_note_rounded,
              heroTag: HeroTags.menuPlan,
              label: 'My plan',
            ),
          ),
        ];

        return SizedBox(
          height: 300 * k,
          child: AnimatedBuilder(
            animation: _float,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < items.length; i++)
                  Positioned(
                    left: _slots[i].$1 * k,
                    top: _slots[i].$2 * k,
                    width: _slots[i].$3 * k,
                    height: _slots[i].$3 * k,
                    child: Transform.translate(offset: drift(i), child: items[i]),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.label,
    required this.onTap,
    required this.child,
    this.labelOnGold = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;

  /// Draws the label over the child (the gold Breathe blob).
  final bool labelOnGold;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label.replaceAll('\n', ' '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: !labelOnGold
            ? child
            : Stack(
                alignment: Alignment.center,
                children: [
                  child,
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppText.body(size: 13, weight: FontWeight.w500, color: context.colors.onAccent),
                  ),
                ],
              ),
      ),
    );
  }
}
