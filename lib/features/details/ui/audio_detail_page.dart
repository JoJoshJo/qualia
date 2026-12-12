import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/media.dart';
import '../../saved/saved_controller.dart';
import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../audio/data/audio_post.dart';
import '../../audio/data/audio_repository.dart';
import '../../player/data/playable.dart';
import '../../player/ui/play_actions.dart';

/// Placeholder page for one of Stan's audio posts.
class AudioDetailPage extends ConsumerWidget {
  const AudioDetailPage({super.key, required this.id, this.initial});

  final String id;
  final AudioPost? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = initial ?? ref.watch(audioPostProvider(id)).value;
    if (post == null) return const DetailScaffold(children: []);

    return DetailScaffold(
      fullBleedHeader: true,
      header: HeroCover(
        tag: HeroTags.audio(post.id),
        borderRadius: BorderRadius.zero,
        child: CoverImage(post.coverAsset),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: QualiaPill(label: post.category.label, active: true),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(post.title, style: AppText.display(size: 32)),
            const SizedBox(height: 6),
            Text(
              '${post.authorName} · ${Format.duration(post.durationSec)} · '
              '${Format.shortDate(post.publishedAt)}',
              style: AppText.body(
                size: 13,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
        PlayTrackButton(
          track: Playable.audio(post),
          coverTag: HeroTags.audio(post.id),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: SaveButton(kind: SavedKind.audio, id: post.id),
        ),
        Text(
          post.description,
          style: AppText.body(
            size: 15,
            color: context.colors.textSecondary,
          ).copyWith(height: 1.55),
        ),
        const ComingSoonNote(
          'Downloads for offline listening come with the audio library.',
        ),
      ],
    );
  }
}
