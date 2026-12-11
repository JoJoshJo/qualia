import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/ui/book_club_tiles.dart';
import '../../book_club/ui/book_cover.dart';

/// Placeholder book page: drawn cover grows in, then details + threads.
class BookDetailPage extends ConsumerWidget {
  const BookDetailPage({super.key, required this.id, this.initial});

  final String id;
  final Book? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = initial ?? ref.watch(bookProvider(id)).value;
    if (book == null) return const DetailScaffold(children: []);
    final threads = ref.watch(threadsProvider).value ?? const [];
    final related = [for (final t in threads) if (t.bookId == book.id) t];

    return DetailScaffold(
      header: SizedBox(
        width: MediaQuery.sizeOf(context).width * 0.46,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: context.colors.isDark ? const Color(0x66000000) : const Color(0x331B2A41),
                blurRadius: 40,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: HeroCover(
            tag: HeroTags.book(book.id),
            borderRadius: BorderRadius.circular(14),
            child: BookCover(book: book),
          ),
        ),
      ),
      children: [
        Column(
          children: [
            Text(book.title, textAlign: TextAlign.center, style: AppText.display(size: 30)),
            const SizedBox(height: 4),
            Text(book.author, style: AppText.body(size: 14, color: context.colors.accent)),
          ],
        ),
        Text(
          book.description,
          style: AppText.body(size: 15, color: context.colors.textSecondary).copyWith(height: 1.55),
        ),
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.local_library_outlined, color: context.colors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Where to get it', style: AppText.body(weight: FontWeight.w500)),
                    Text(book.whereToGet, style: AppText.sub(context)),
                    const SizedBox(height: 10),
                    BookLinks(book: book),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (related.isNotEmpty) ...[
          const SectionLabel('Discussion'),
          for (final t in related) ThreadRow(thread: t),
        ],
      ],
    );
  }
}
