import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/layout.dart';
import '../../player/data/playable.dart';
import '../../player/ui/play_actions.dart';
import '../../saved/saved_controller.dart';
import '../../podcast/data/episode.dart';
import '../../podcast/data/podcast_repository.dart';

/// Placeholder episode page: the cover grows in from the list.
class EpisodeDetailPage extends ConsumerWidget {
  const EpisodeDetailPage({super.key, required this.id, this.initial});

  final String id;

  /// Passed from the list so the Hero has a target on the first frame.
  final Episode? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episode = initial ?? ref.watch(episodeProvider(id)).value;
    if (episode == null) return const DetailScaffold(children: []);

    final coverSize = MediaQuery.sizeOf(context).width * 0.66;
    return DetailScaffold(
      header: SizedBox.square(
        dimension: coverSize,
        child: HeroCover(
          tag: HeroTags.episode(episode.id),
          borderRadius: BorderRadius.circular(28),
          child: Image.asset(episode.imageAsset, fit: BoxFit.cover),
        ),
      ),
      children: [
        Column(
          children: [
            Text(
              'Episode ${episode.number} · ${Format.shortDate(episode.publishedAt)} · '
              '${Format.duration(episode.durationSec)}',
              textAlign: TextAlign.center,
              style: AppText.body(size: 12, color: context.colors.accent),
            ),
            const SizedBox(height: 8),
            Text(
              episode.title,
              textAlign: TextAlign.center,
              style: AppText.display(size: 28),
            ),
          ],
        ),
        PlayTrackButton(
          track: Playable.episode(episode),
          coverTag: HeroTags.episode(episode.id),
          label: 'Play episode',
        ),
        Center(
          child: SaveButton(kind: SavedKind.episode, id: episode.id),
        ),
        Text(
          episode.description,
          style: AppText.body(
            size: 15,
            color: context.colors.textSecondary,
          ).copyWith(height: 1.55),
        ),
        const ComingSoonNote(
          'Downloads for offline listening come with the podcast feed.',
        ),
      ],
    );
  }
}
