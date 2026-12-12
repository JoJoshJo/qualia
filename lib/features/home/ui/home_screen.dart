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
import '../../auth/data/session.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/ui/book_club_tiles.dart';
import '../../meditate/data/meditate_catalog.dart';
import '../../plan/ui/today_plan_card.dart';
import '../../podcast/data/podcast_repository.dart';
import '../../podcast/ui/episode_tiles.dart';

/// Home: greeting, today's plan (or "Build your plan"), quick bubbles, latest episode, newest from Stan,
/// this month's book. Everything taps through with a Hero.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = ref.watch(sessionProvider.select((s) => s.profile?.firstName));
    final episode = ref.watch(latestEpisodeProvider);
    final audio = ref.watch(newestAudioProvider);
    final month = ref.watch(clubMonthProvider);
    final poll = ref.watch(activePollProvider).value;

    return TabScrollView(
      title: 'Qualia',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              firstName == null ? _greeting() : '${_greeting()}, $firstName',
              style: AppText.sub(context),
            ),
            const SizedBox(height: 4),
            Text('What would help\nyou today?', style: AppText.display()),
          ],
        ),
        const TodayPlanCard(),
        const _QuickBubbles(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Latest episode'),
            AsyncSlot(
              value: episode,
              height: 116,
              builder: (e) => e == null ? const SizedBox.shrink() : EpisodeCard(episode: e),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('New from Stan'),
            AsyncSlot(
              value: audio,
              height: 210,
              builder: (p) => p == null ? const SizedBox.shrink() : AudioCard(post: p),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Book club'),
            AsyncSlot(
              value: month,
              height: 140,
              builder: (m) => MonthBookCard(
                month: m,
                footer: poll == null
                    ? null
                    : const GoldChip('Vote open for next month', icon: Icons.how_to_vote_outlined),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Breathe / Rain / Ocean / Sleep: circles that grow into their pages,
/// drifting slowly sideways.
class _QuickBubbles extends StatelessWidget {
  const _QuickBubbles();

  static const _size = 68.0;

  @override
  Widget build(BuildContext context) {
    final rain = MeditateCatalog.sound('rain')!;
    final ocean = MeditateCatalog.sound('ocean')!;
    final night = MeditateCatalog.sound('night')!;
    Widget hero(bool on, Object tag, Widget child, {BoxShape shape = BoxShape.rectangle, bool clip = true}) =>
        on ? HeroCover(tag: tag, shape: shape, clip: clip, child: child) : child;

    final items = <(String, String, Widget Function(bool hero))>[
      ('Breathe', Routes.breathe, (h) => hero(h, HeroTags.breathe, const GoldBlob(size: _size), clip: false)),
      (rain.name, Routes.sound(rain.id), (h) => _photoCircle(context, h ? HeroTags.sound(rain.id) : null, rain.imageAsset!)),
      (ocean.name, Routes.sound(ocean.id), (h) => _photoCircle(context, h ? HeroTags.sound(ocean.id) : null, ocean.imageAsset!)),
      ('Sleep', Routes.sleep, (h) => _photoCircle(context, h ? HeroTags.sleep : null, night.imageAsset!)),
    ];
    return DriftCarousel(
      itemCount: items.length,
      itemExtent: 96,
      height: _size + 30,
      itemBuilder: (context, i, isHero) {
        final (label, route, child) = items[i];
        return Center(
          child: _QuickBubble(label: label, onTap: () => context.push(route), child: child(isHero)),
        );
      },
    );
  }

  static Widget _photoCircle(BuildContext context, Object? tag, String asset) {
    final image = Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.colors.glassBorder, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: tag == null
            ? ClipOval(child: image)
            : HeroCover(tag: tag, shape: BoxShape.circle, child: image),
      ),
    );
  }
}

class _QuickBubble extends StatelessWidget {
  const _QuickBubble({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            SizedBox.square(dimension: _QuickBubbles._size, child: child),
            const SizedBox(height: 8),
            Text(label, style: AppText.body(size: 12, weight: FontWeight.w500, color: context.colors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
