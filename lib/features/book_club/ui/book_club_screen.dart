import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/book_club_models.dart';
import '../data/book_club_repository.dart';
import '../data/club_rules.dart';
import '../state/club_local.dart';
import 'book_club_tiles.dart';
import 'book_cover.dart';

/// Book club tab: this month's book, the vote, threads, recommend.
class BookClubScreen extends ConsumerWidget {
  const BookClubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(clubMonthProvider);
    final poll = ref.watch(activePollProvider);
    final threads = ref.watch(threadsProvider);

    return TabScrollView(
      title: 'Book club',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Book club', style: AppText.sub(context)),
            const SizedBox(height: 4),
            Text('Read together,\nthink together.', style: AppText.display()),
          ],
        ),
        AsyncSlot(value: month, height: 260, builder: (m) => _ThisMonthCard(month: m)),
        AsyncSlot(
          value: poll,
          height: 240,
          builder: (p) => p == null ? const SizedBox.shrink() : VoteCard(poll: p),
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
              Icon(Icons.lightbulb_outline_rounded, color: context.colors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recommend a book', style: AppText.body(weight: FontWeight.w500)),
                    Text('Suggest one for a future vote', style: AppText.sub(context)),
                  ],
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

/// Cover, title, author, description, reading schedule, where to get it.
class _ThisMonthCard extends ConsumerWidget {
  const _ThisMonthCard({required this.month});

  final ClubMonth month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final book = month.book;
    final schedule = month.scheduleLine(ref.watch(clockProvider)());
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: () => openBook(context, book),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 84,
                child: HeroCover(
                  tag: HeroTags.book(book.id),
                  borderRadius: BorderRadius.circular(10),
                  child: BookCover(book: book),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${Format.monthName(month.month)}\'s book',
                        style: AppText.body(size: 12, color: c.accent)),
                    const SizedBox(height: 4),
                    Text(book.title, style: AppText.display(size: 22)),
                    const SizedBox(height: 2),
                    Text(book.author, style: AppText.sub(context, size: 13)),
                    const SizedBox(height: 8),
                    Text(
                      book.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(size: 13, color: c.textSecondary).copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (schedule != null) ...[
            const SizedBox(height: 14),
            GoldChip(schedule, icon: Icons.event_note_outlined),
          ],
          const SizedBox(height: 14),
          Text('Where to get it', style: AppText.sub(context, size: 12)),
          const SizedBox(height: 8),
          BookLinks(book: book),
        ],
      ),
    );
  }
}

/// The vote while it's open (tap a book; change any time before it closes),
/// then the winner as next month's book.
class VoteCard extends ConsumerWidget {
  const VoteCard({super.key, required this.poll});

  final BookPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final mine = ref.watch(clubLocalProvider.select((s) => s.votes[poll.id]));
    final open = ClubRules.isOpen(poll, now);
    final percents = ClubRules.percents(poll, mine);
    final total = ClubRules.total(poll, mine);

    if (!open) {
      final winner = ClubRules.winner(poll, mine);
      return GlassCard(
        borderColor: c.highlightBorder,
        onTap: () => openBook(context, winner),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: HeroCover(
                tag: HeroTags.book(winner.id),
                borderRadius: BorderRadius.circular(8),
                child: BookCover(book: winner),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Next month\'s book', style: AppText.body(size: 12, color: c.accent)),
                  const SizedBox(height: 4),
                  Text(winner.title, style: AppText.display(size: 20)),
                  Text(winner.author, style: AppText.sub(context, size: 13)),
                  const SizedBox(height: 6),
                  Text('Won with ${percents[winner.id]}% of $total votes', style: AppText.sub(context)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Vote open · closes ${Format.shortDate(poll.closesAt)}',
                style: AppText.body(size: 12, color: c.accent),
              ),
              const Spacer(),
              Text('$total votes', style: AppText.sub(context)),
            ],
          ),
          const SizedBox(height: 4),
          Text(poll.title, style: AppText.display(size: 20)),
          const SizedBox(height: 12),
          for (final book in poll.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _VoteOption(
                book: book,
                percent: percents[book.id] ?? 0,
                fraction: ClubRules.share(poll, mine, book.id),
                mine: mine == book.id,
                onTap: () => ref.read(clubLocalProvider.notifier).vote(poll, book.id),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            mine == null
                ? 'Tap a book to vote. One vote each; you can change it until it closes.'
                : 'You can change your vote until ${Format.shortDate(poll.closesAt)}.',
            style: AppText.sub(context),
          ),
        ],
      ),
    );
  }
}

class _VoteOption extends StatelessWidget {
  const _VoteOption({
    required this.book,
    required this.percent,
    required this.fraction,
    required this.mine,
    required this.onTap,
  });

  final Book book;
  final int percent;
  final double fraction;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: mine,
      label: '${book.title} by ${book.author}, $percent percent${mine ? ', your vote' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Motion.short,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: mine ? c.accent.withValues(alpha: 0.1) : Colors.transparent,
            border: Border.all(color: mine ? c.highlightBorder : Colors.transparent),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: ClipRRect(borderRadius: BorderRadius.circular(4), child: BookCover(book: book)),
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
                            style: AppText.body(size: 13, weight: mine ? FontWeight.w600 : FontWeight.w400),
                          ),
                        ),
                        if (mine) ...[
                          Icon(Icons.check_circle_rounded, size: 15, color: c.accent),
                          const SizedBox(width: 4),
                        ],
                        Text('$percent%', style: AppText.sub(context)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    VoteBar(fraction: fraction),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold bar that slides to its new length when votes change.
class VoteBar extends StatelessWidget {
  const VoteBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 4,
      decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(4)),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fraction.clamp(0, 1)),
        duration: Motion.reduced(context) ? Duration.zero : Motion.medium,
        curve: Motion.curve,
        builder: (_, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(
              gradient: c.goldProgress,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [BoxShadow(color: c.goldShadow, blurRadius: 8)],
            ),
          ),
        ),
      ),
    );
  }
}
