import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../data/book_club_models.dart';
import '../data/book_club_repository.dart';
import 'book_club_tiles.dart';
import 'book_cover.dart';

/// Book club tab: this month's book, the active vote, threads, recommend.
class BookClubScreen extends ConsumerWidget {
  const BookClubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(clubMonthProvider);
    final poll = ref.watch(activePollProvider);
    final threads = ref.watch(threadsProvider);

    return TabScrollView(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Book club', style: AppText.sub()),
            const SizedBox(height: 4),
            Text('Read together,\nthink together.', style: AppText.display()),
          ],
        ),
        AsyncSlot(
          value: month,
          height: 140,
          builder: (m) => MonthBookCard(
            month: m,
            coverWidth: 84,
            footer: const GoldChip('Week 1 discussion open', icon: Icons.forum_outlined),
          ),
        ),
        AsyncSlot(
          value: poll,
          height: 220,
          builder: (p) => p == null ? const SizedBox.shrink() : _PollCard(poll: p),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Threads'),
            AsyncSlot(
              value: threads,
              height: 200,
              builder: (list) => Column(
                children: [
                  for (final t in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ThreadRow(thread: t),
                    ),
                ],
              ),
            ),
          ],
        ),
        GlassCard(
          padding: const EdgeInsets.all(16),
          onTap: () => context.push(Routes.recommend),
          child: Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommend a book', style: AppText.body(weight: FontWeight.w500)),
                    Text('Suggest one for a future vote', style: AppText.sub()),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.mist),
            ],
          ),
        ),
      ],
    );
  }
}

class _PollCard extends StatelessWidget {
  const _PollCard({required this.poll});

  final BookPoll poll;

  @override
  Widget build(BuildContext context) {
    final total = poll.totalVotes;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Vote open · closes ${Format.shortDate(poll.closesAt)}',
                style: AppText.body(size: 12, color: AppColors.accent),
              ),
              const Spacer(),
              Text('$total votes', style: AppText.sub()),
            ],
          ),
          const SizedBox(height: 4),
          Text(poll.title, style: AppText.display(size: 20)),
          const SizedBox(height: 14),
          for (final book in poll.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: BookCover(book: book),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${book.title} · ${book.author}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(size: 13),
                              ),
                            ),
                            Text(
                              '${total == 0 ? 0 : (100 * (poll.votes[book.id] ?? 0) / total).round()}%',
                              style: AppText.sub(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _VoteBar(fraction: total == 0 ? 0 : (poll.votes[book.id] ?? 0) / total),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          GoldButton(
            label: 'Cast your vote',
            expand: true,
            onPressed: () => context.push(Routes.vote),
          ),
        ],
      ),
    );
  }
}

class _VoteBar extends StatelessWidget {
  const _VoteBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0, 1),
        child: Container(
          decoration: BoxDecoration(
            gradient: AppGradients.goldProgress,
            borderRadius: BorderRadius.circular(4),
            boxShadow: const [BoxShadow(color: Color(0x80D9B26F), blurRadius: 8)],
          ),
        ),
      ),
    );
  }
}
