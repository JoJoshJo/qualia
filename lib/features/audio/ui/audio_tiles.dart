import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/media.dart';
import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/photo_card.dart';
import '../../player/data/playable.dart';
import '../../player/ui/play_actions.dart';
import '../data/audio_post.dart';

void openAudio(BuildContext context, AudioPost p) =>
    context.push(Routes.audio(p.id), extra: p);

/// Big photo card: "New from Stan" on Home.
class AudioCard extends ConsumerWidget {
  const AudioCard({super.key, required this.post});

  final AudioPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PhotoCard(
      imageAsset: post.coverAsset,
      heroTag: HeroTags.audio(post.id),
      eyebrow: '${post.category.label} · ${Format.relative(post.publishedAt)}',
      title: post.title,
      subtitle: '${post.authorName} · ${Format.duration(post.durationSec)}',
      height: 210,
      trailing: GoldPlayIcon(
        label: 'Play ${post.title}',
        onTap: () => playAndOpen(context, ref, Playable.audio(post), coverTag: HeroTags.audio(post.id)),
      ),
      onTap: () => openAudio(context, post),
    );
  }
}

/// Row for Stan's audio list.
class AudioRow extends StatelessWidget {
  const AudioRow({super.key, required this.post});

  final AudioPost post;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(10),
      radius: 20,
      onTap: () => openAudio(context, post),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 60,
            child: HeroCover(
              tag: HeroTags.audio(post.id),
              borderRadius: BorderRadius.circular(14),
              child: CoverImage(post.coverAsset),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(post.title, style: AppText.body(size: 14, weight: FontWeight.w500)),
                const SizedBox(height: 3),
                Text(
                  '${post.category.label} · ${Format.duration(post.durationSec)}',
                  style: AppText.sub(context),
                ),
              ],
            ),
          ),
          Icon(Icons.play_circle_outline_rounded, color: context.colors.accent, size: 28),
        ],
      ),
    );
  }
}
