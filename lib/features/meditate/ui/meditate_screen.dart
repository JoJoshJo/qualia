import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/drift_carousel.dart';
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
      title: 'Meditate',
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

/// Four bubbles drifting slowly sideways: Breathe (gold), Sounds, Stan's
/// meditations, My plan. Different sizes and heights keep it organic.
class _BubbleMenu extends StatelessWidget {
  const _BubbleMenu();

  static const _height = 176.0;

  // (diameter, vertical alignment) per bubble.
  static const _slots = [(136.0, -0.5), (100.0, 0.7), (118.0, -0.15), (92.0, 0.8)];

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, Widget Function(bool hero, double size))>[
      (
        'Breathe',
        Routes.breathe,
        (h, d) => h
            ? HeroCover(tag: HeroTags.breathe, clip: false, child: GoldBlob(size: d))
            : GoldBlob(size: d),
      ),
      (
        'Sounds',
        Routes.sounds,
        (h, _) => MenuBubble(icon: Icons.graphic_eq_rounded, heroTag: h ? HeroTags.menuSounds : null, label: 'Sounds'),
      ),
      (
        'Stan\'s\nmeditations',
        Routes.stanAudio,
        (h, _) => MenuBubble(
              icon: Icons.headphones_rounded,
              heroTag: h ? HeroTags.menuStan : null,
              label: 'Stan\'s\nmeditations',
            ),
      ),
      (
        'My plan',
        Routes.plan,
        (h, _) => MenuBubble(icon: Icons.event_note_rounded, heroTag: h ? HeroTags.menuPlan : null, label: 'My plan'),
      ),
    ];
    return DriftCarousel(
      itemCount: items.length,
      itemExtent: 148,
      height: _height,
      itemBuilder: (context, i, hero) {
        final (label, route, child) = items[i];
        final (d, y) = _slots[i];
        return Align(
          alignment: Alignment(0, y),
          child: SizedBox.square(
            dimension: d,
            child: _Bubble(
              label: label,
              onTap: () => context.push(route),
              labelOnGold: i == 0,
              child: child(hero, d),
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
