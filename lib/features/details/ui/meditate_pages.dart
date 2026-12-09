import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_blob.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../mock/mock_assets.dart';
import '../../audio/data/audio_repository.dart';
import '../../audio/ui/audio_tiles.dart';
import '../../meditate/data/meditate_catalog.dart';
import '../../meditate/ui/sound_tiles.dart';

/// Breathe: the gold blob grows in, then the three patterns.
class BreathePage extends StatelessWidget {
  const BreathePage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width * 0.5;
    return DetailScaffold(
      header: Padding(
        padding: const EdgeInsets.all(24),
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
              'Pick a rhythm. The blob will breathe with you.',
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: context.colors.textSecondary),
            ),
          ],
        ),
        for (final p in MeditateCatalog.breathing)
          GlassCard(
            padding: const EdgeInsets.all(16),
            radius: 20,
            onTap: () => showComingSoon(context, 'Guided breathing arrives with the Meditate hub.'),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: AppText.body(size: 15, weight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(p.description, style: AppText.sub(context)),
                    ],
                  ),
                ),
                Text(p.rhythm, style: AppText.display(size: 20, color: context.colors.accent)),
              ],
            ),
          ),
      ],
    );
  }
}

/// One ambient sound: the photo grows into a full-bleed header.
class SoundDetailPage extends StatelessWidget {
  const SoundDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final sound = MeditateCatalog.sound(id);
    if (sound == null) return const DetailScaffold(children: []);
    return DetailScaffold(
      fullBleedHeader: true,
      header: HeroCover(
        tag: HeroTags.sound(sound.id),
        borderRadius: BorderRadius.zero,
        child: Image.asset(sound.imageAsset, fit: BoxFit.cover),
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
          label: 'Play',
          icon: Icons.play_arrow_rounded,
          expand: true,
          onPressed: () => showComingSoon(context, 'Sounds arrive with the Meditate hub.'),
        ),
        const ComingSoonNote('Mix up to three sounds and set a timer, coming with the Meditate hub.'),
      ],
    );
  }
}

/// All ambient sounds.
class SoundsPage extends StatelessWidget {
  const SoundsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.sizeOf(context).width - 44 - 12) / 2;
    return DetailScaffold(
      children: [
        Text('Sounds', style: AppText.display(size: 32)),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final s in MeditateCatalog.sounds) SoundTile(sound: s, width: w, height: w * 1.2),
          ],
        ),
        const ComingSoonNote('Fire and wind, plus the mixer, come with the Meditate hub.'),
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
  });

  final String eyebrow;
  final String title;
  final String body;
  final String imageAsset;
  final String note;
  final Object? heroTag;

  factory PlaceholderPage.plan() => const PlaceholderPage(
        eyebrow: 'My plan',
        title: 'A week that fits you',
        body: 'Answer a few questions and get a gentle weekly plan of breathing, '
            'sounds and Stan\'s meditations. Change it any time.',
        imageAsset: Photos.empty2,
        note: 'The plan quiz is coming soon.',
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
    return DetailScaffold(
      fullBleedHeader: true,
      headerHeight: 300,
      header: heroTag == null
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
