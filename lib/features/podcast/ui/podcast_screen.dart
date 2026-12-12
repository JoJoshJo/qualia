import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/layout.dart';
import '../data/podcast_repository.dart';
import 'episode_tiles.dart';

/// Podcast tab: show header + episode list (mock RSS data).
class PodcastScreen extends ConsumerWidget {
  const PodcastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final show = ref.watch(podcastShowProvider);
    final episodes = ref.watch(episodesProvider);

    return TabScrollView(
      title: 'Podcast',
      gap: 12,
      children: [
        AsyncSlot(
          value: show,
          height: 132,
          builder: (show) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Podcast', style: AppText.sub(context)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: context.colors.highlightBorder),
                        boxShadow: [BoxShadow(color: context.colors.goldShadow, blurRadius: 36)],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(show.coverAsset, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(show.title, style: AppText.display(size: 26)),
                          const SizedBox(height: 4),
                          Text('Hosted by Stan', style: AppText.body(size: 13, color: context.colors.accent)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  show.description,
                  style: AppText.body(size: 14, color: context.colors.textSecondary).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
        SectionLabel(
          'Episodes',
          trailing: episodes.hasValue
              ? Text('${episodes.requireValue.length}', style: AppText.sub(context, size: 13))
              : null,
        ),
        ...switch (episodes) {
          AsyncData(:final value) => [for (final e in value) EpisodeRow(episode: e)],
          _ => [AsyncSlot(value: episodes, height: 80, builder: (_) => const SizedBox())],
        },
      ],
    );
  }
}
