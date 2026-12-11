import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../mock/mock_assets.dart';
import '../../audio/data/audio_repository.dart';
import '../../audio/ui/audio_tiles.dart';
import '../../meditate/data/meditate_catalog.dart';
import '../../meditate/ui/menu_bubble.dart';
import '../../meditate/ui/mixer_widgets.dart';
import '../../meditate/ui/sound_tiles.dart';
import '../../player/state/mixer_controller.dart';

/// One ambient sound: the photo grows into a full-bleed header.
class SoundDetailPage extends ConsumerWidget {
  const SoundDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sound = MeditateCatalog.sound(id);
    if (sound == null) return const DetailScaffold(children: []);
    final mix = ref.watch(mixerProvider);
    final playing = mix.playing && mix.contains(id);
    return DetailScaffold(
      fullBleedHeader: true,
      header: HeroCover(
        tag: HeroTags.sound(sound.id),
        borderRadius: BorderRadius.zero,
        child: SoundArt(sound: sound),
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ambient sound', style: AppText.body(size: 12, color: context.colors.accent)),
            const SizedBox(height: 4),
            Text(sound.name, style: AppText.display(size: 34)),
            const SizedBox(height: 6),
            Text(sound.description, style: AppText.body(size: 15, color: context.colors.textSecondary)),
          ],
        ),
        GoldButton(
          label: playing ? 'Pause' : 'Play',
          icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          expand: true,
          onPressed: () {
            final ctrl = ref.read(mixerProvider.notifier);
            playing ? ctrl.pause() : ctrl.solo(id);
          },
        ),
        GlassCard(
          padding: const EdgeInsets.all(16),
          onTap: () => context.push(Routes.sounds),
          child: Row(
            children: [
              Icon(Icons.tune_rounded, color: context.colors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Mix up to three sounds and set a timer',
                  style: AppText.body(weight: FontWeight.w500),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
            ],
          ),
        ),
      ],
    );
  }
}

/// The sound mixer: up to three sounds at once, each with its own volume.
class SoundsPage extends StatelessWidget {
  const SoundsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.sizeOf(context).width - 44 - 12) / 2;
    return DetailScaffold(
      header: const MenuBubble(
        icon: Icons.graphic_eq_rounded,
        heroTag: HeroTags.menuSounds,
        size: 110,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sounds', style: AppText.display(size: 32)),
            const SizedBox(height: 4),
            Text('Mix up to three. Set a timer to drift off.', style: AppText.sub(context, size: 13)),
          ],
        ),
        const MixCard(),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final s in MeditateCatalog.sounds) MixTile(sound: s, width: w, height: w * 1.05),
          ],
        ),
      ],
    );
  }
}

/// Stan's audio, newest first.
class StanAudioPage extends ConsumerWidget {
  const StanAudioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(audioPostsProvider).value ?? const [];
    return DetailScaffold(
      header: const MenuBubble(
        icon: Icons.headphones_rounded,
        heroTag: HeroTags.menuStan,
        size: 110,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('From Stan', style: AppText.sub(context)),
            const SizedBox(height: 4),
            Text('Meditations\nand talks', style: AppText.display(size: 32)),
          ],
        ),
        for (final p in posts) AudioRow(post: p),
      ],
    );
  }
}

/// Generic placeholder with a full-bleed photo (plan, sleep, vote, recommend).
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.imageAsset,
    required this.note,
    this.heroTag,
    this.bubbleIcon,
  });

  final String eyebrow;
  final String title;
  final String body;
  final String imageAsset;
  final String note;
  final Object? heroTag;

  /// Shows a menu bubble header (with [heroTag]) instead of the photo.
  final IconData? bubbleIcon;

  factory PlaceholderPage.plan() => const PlaceholderPage(
        eyebrow: 'My plan',
        title: 'A week that fits you',
        body: 'Answer a few questions and get a gentle weekly plan of breathing, '
            'sounds and Stan\'s meditations. Change it any time.',
        imageAsset: Photos.empty2,
        note: 'The plan quiz is coming soon.',
        heroTag: HeroTags.menuPlan,
        bubbleIcon: Icons.event_note_rounded,
      );

  factory PlaceholderPage.sleep() => const PlaceholderPage(
        eyebrow: 'Sleep',
        title: 'Wind down',
        body: 'Night sounds, slow breathing and sleep meditations from Stan, '
            'with a sleep timer on everything.',
        imageAsset: Photos.soundscapeNight,
        note: 'Sleep sessions arrive with the Meditate hub.',
        heroTag: HeroTags.sleep,
      );

  factory PlaceholderPage.vote() => const PlaceholderPage(
        eyebrow: 'Book vote',
        title: 'Choose next month\'s book',
        body: 'One vote per member. The winner becomes next month\'s book.',
        imageAsset: Photos.empty3,
        note: 'Voting opens with the book club step.',
      );

  factory PlaceholderPage.recommend() => const PlaceholderPage(
        eyebrow: 'Recommend a book',
        title: 'What should we read?',
        body: 'Share a title, the author and why it moved you. Admins pick vote '
            'candidates from these.',
        imageAsset: Photos.empty1,
        note: 'Recommendations open with the book club step.',
      );

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(imageAsset, fit: BoxFit.cover);
    final icon = bubbleIcon;
    return DetailScaffold(
      fullBleedHeader: icon == null,
      headerHeight: 300,
      header: icon != null
          ? MenuBubble(icon: icon, heroTag: heroTag ?? icon, size: 110)
          : heroTag == null
          ? image
          : HeroCover(tag: heroTag!, borderRadius: BorderRadius.zero, child: image),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(eyebrow, style: AppText.body(size: 12, color: context.colors.accent)),
            const SizedBox(height: 4),
            Text(title, style: AppText.display(size: 32)),
          ],
        ),
        Text(body, style: AppText.body(size: 15, color: context.colors.textSecondary).copyWith(height: 1.55)),
        ComingSoonNote(note),
      ],
    );
  }
}
