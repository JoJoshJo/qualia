import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/ui/book_club_tiles.dart';

/// Placeholder thread page: the opening post and replies (mock).
class ThreadDetailPage extends ConsumerWidget {
  const ThreadDetailPage({super.key, required this.id, this.initial});

  final String id;
  final ClubThread? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thread = initial ?? ref.watch(threadProvider(id)).value;
    if (thread == null) return const DetailScaffold(children: []);
    final posts = ref.watch(threadPostsProvider(thread.id)).value ?? const [];

    return DetailScaffold(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (thread.isPinned) const GoldChip('Pinned', icon: Icons.push_pin_rounded),
                if (thread.isLocked) const GoldChip('Locked', icon: Icons.lock_outline_rounded),
                GoldChip('${thread.replyCount} replies', icon: Icons.chat_bubble_outline_rounded),
              ],
            ),
            const SizedBox(height: 14),
            Text(thread.title, style: AppText.display(size: 30)),
            const SizedBox(height: 8),
            Text(
              'Started by ${thread.authorName} (admin)',
              style: AppText.body(size: 13, color: AppColors.mist),
            ),
          ],
        ),
        Text(thread.body, style: AppText.body(size: 15).copyWith(height: 1.55)),
        const SectionLabel('Replies'),
        if (posts.isEmpty)
          Text('No replies yet in the mock data.', style: AppText.sub(size: 13))
        else
          for (final p in posts) _PostCard(post: p),
        ComingSoonNote(
          thread.isLocked
              ? 'This thread is locked.'
              : 'Replying, likes and reporting arrive with the book club step.',
        ),
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.post});

  final ThreadPost post;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              QualiaAvatar(name: post.authorName, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(post.authorName, style: AppText.body(size: 14, weight: FontWeight.w500)),
              ),
              Text(Format.relative(post.postedAt), style: AppText.sub()),
            ],
          ),
          const SizedBox(height: 10),
          Text(post.body, style: AppText.body(size: 14).copyWith(height: 1.45)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.favorite_border_rounded, size: 16, color: AppColors.mist),
              const SizedBox(width: 4),
              Text('${post.likes}', style: AppText.sub()),
            ],
          ),
        ],
      ),
    );
  }
}
