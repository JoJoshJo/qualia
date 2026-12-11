import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../data/book_club_models.dart';
import '../data/book_club_repository.dart';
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

/// "Where to get it" links; they open in the browser.
class BookLinks extends StatelessWidget {
  const BookLinks({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (book.links.isEmpty) return Text(book.whereToGet, style: AppText.sub(context));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final l in book.links)
          Semantics(
            link: true,
            label: '${l.label}, opens in your browser',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => openLink(context, l.url),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: c.glassFill,
                  border: Border.all(color: c.glassBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.label, style: AppText.body(size: 12, weight: FontWeight.w500, color: c.text)),
                    const SizedBox(width: 4),
                    Icon(Icons.open_in_new_rounded, size: 13, color: c.accent),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

Future<void> openLink(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((Object _) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn\'t open the link.')));
  }
}

/// A thread in the list: title, reply count, last activity. The open
/// discussion gets a gold border; locked threads show a lock.
class ThreadRow extends ConsumerWidget {
  const ThreadRow({super.key, required this.thread});

  final ClubThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(threadStatsProvider(thread.id));
    final last = stats.last ?? thread.createdAt;
    final icon = thread.isOpenDiscussion
        ? Icons.forum_outlined
        : thread.isLocked
            ? Icons.lock_outline_rounded
            : Icons.menu_book_outlined;
    final c = context.colors;
    return Semantics(
      label: [
        thread.title,
        if (thread.isPinned) 'pinned',
        if (thread.isLocked) 'locked',
        '${stats.replies} ${stats.replies == 1 ? 'reply' : 'replies'}',
        'last activity ${Format.relative(last)}',
      ].join(', '),
      button: true,
      excludeSemantics: true,
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        radius: 20,
        borderColor: thread.isOpenDiscussion ? c.highlightBorder : null,
        onTap: () => openThread(context, thread),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: thread.isOpenDiscussion ? c.gold : null,
                color: thread.isOpenDiscussion ? null : c.glassFill,
              ),
              child: Icon(icon, size: 20, color: thread.isOpenDiscussion ? c.onAccent : c.textSecondary),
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
                      if (thread.isLocked) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.lock_rounded, size: 13, color: c.textSecondary),
                      ],
                      if (thread.isPinned) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.push_pin_rounded, size: 14, color: c.accent),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${stats.replies} ${stats.replies == 1 ? 'reply' : 'replies'} · ${Format.relative(last)}',
                    style: AppText.sub(context),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
