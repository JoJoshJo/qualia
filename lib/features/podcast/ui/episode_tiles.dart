import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/photo_card.dart';
import '../data/episode.dart';

void openEpisode(BuildContext context, Episode e) =>
    context.push(Routes.episode(e.id), extra: e);

/// Large card: "Latest episode" on Home.
class EpisodeCard extends StatelessWidget {
  const EpisodeCard({super.key, required this.episode});

  final Episode episode;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      onTap: () => openEpisode(context, episode),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 92,
            child: HeroCover(
              tag: HeroTags.episode(episode.id),
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(episode.imageAsset, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Episode ${episode.number} · ${Format.relative(episode.publishedAt)}',
                  style: AppText.body(size: 12, color: AppColors.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  episode.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(size: 19).copyWith(height: 1.15),
                ),
                const SizedBox(height: 4),
                Text(Format.duration(episode.durationSec), style: AppText.sub()),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const GoldPlayIcon(),
        ],
      ),
    );
  }
}

/// Compact row for the episode list.
class EpisodeRow extends StatelessWidget {
  const EpisodeRow({super.key, required this.episode});

  final Episode episode;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(10),
      radius: 20,
      onTap: () => openEpisode(context, episode),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 60,
            child: HeroCover(
              tag: HeroTags.episode(episode.id),
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(episode.imageAsset, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  episode.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(size: 14, weight: FontWeight.w500),
                ),
                const SizedBox(height: 3),
                Text(
                  '#${episode.number} · ${Format.shortDate(episode.publishedAt)} · '
                  '${Format.duration(episode.durationSec)}',
                  style: AppText.sub(),
                ),
              ],
            ),
          ),
          const Icon(Icons.play_circle_outline_rounded, color: AppColors.accent, size: 28),
        ],
      ),
    );
  }
}
