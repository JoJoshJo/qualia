import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../data/book_club_models.dart';
import 'book_cover.dart';

void openBook(BuildContext context, Book b) => context.push(Routes.book(b.id), extra: b);

void openThread(BuildContext context, ClubThread t) =>
    context.push(Routes.thread(t.id), extra: t);

/// The month's book: cover grows into the book page.
class MonthBookCard extends StatelessWidget {
  const MonthBookCard({super.key, required this.month, this.coverWidth = 76, this.footer});

  final ClubMonth month;
  final double coverWidth;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final book = month.book;
    return GlassCard(
      padding: const EdgeInsets.all(12),
      onTap: () => openBook(context, book),
      child: Row(
        children: [
          SizedBox(
            width: coverWidth,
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
                Text(
                  '${Format.monthName(month.month)}\'s book',
                  style: AppText.body(size: 12, color: context.colors.accent),
                ),
                const SizedBox(height: 4),
                Text(book.title, style: AppText.display(size: 22)),
                const SizedBox(height: 2),
                Text(book.author, style: AppText.sub(context, size: 13)),
                if (footer != null) ...[const SizedBox(height: 10), footer!],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
        ],
      ),
    );
  }
}

/// Small gold-outlined chip.
class GoldChip extends StatelessWidget {
  const GoldChip(this.label, {super.key, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: context.colors.accent.withValues(alpha: 0.12),
        border: Border.all(color: context.colors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: context.colors.accent),
            const SizedBox(width: 5),
          ],
          Text(label, style: AppText.body(size: 11, weight: FontWeight.w500, color: context.colors.accent)),
        ],
      ),
    );
  }
}

/// A thread in the list. The open discussion gets a gold border.
class ThreadRow extends StatelessWidget {
  const ThreadRow({super.key, required this.thread});

  final ClubThread thread;

  @override
  Widget build(BuildContext context) {
    final icon = thread.isOpenDiscussion
        ? Icons.forum_outlined
        : thread.isLocked
            ? Icons.lock_outline_rounded
            : Icons.menu_book_outlined;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      borderColor: thread.isOpenDiscussion ? context.colors.highlightBorder : null,
      onTap: () => openThread(context, thread),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: thread.isOpenDiscussion ? context.colors.gold : null,
              color: thread.isOpenDiscussion ? null : context.colors.glassFill,
            ),
            child: Icon(
              icon,
              size: 20,
              color: thread.isOpenDiscussion ? context.colors.onAccent : context.colors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        thread.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body(size: 14, weight: FontWeight.w500),
                      ),
                    ),
                    if (thread.isPinned) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.push_pin_rounded, size: 14, color: context.colors.accent),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${thread.authorName} · ${thread.replyCount} replies · '
                  '${Format.relative(thread.lastActivity)}',
                  style: AppText.sub(context),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
        ],
      ),
    );
  }
}
