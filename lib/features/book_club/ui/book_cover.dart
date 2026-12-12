import 'package:flutter/material.dart';

import '../../../core/media.dart';
import '../../../core/theme/app_theme.dart';
import '../data/book_club_models.dart';

/// A drawn book cover (2:3) until real cover images are added.
/// Text scales with the cover's width, so it can fly as a Hero.
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book});

  final Book book;

  static const _palettes = [
    [Color(0xFF3B5573), Color(0xFF1B2A41)], // slate → navy
    [Color(0xFF6E5432), Color(0xFF2B2117)], // bronze
    [Color(0xFF41615A), Color(0xFF182A2A)], // sage
    [Color(0xFF5A4466), Color(0xFF1E1828)], // dusk
  ];

  @override
  Widget build(BuildContext context) {
    final photo = book.coverPath;
    if (photo != null) {
      return AspectRatio(aspectRatio: 2 / 3, child: CoverImage(photo));
    }
    final colors = _palettes[book.coverStyle % _palettes.length];
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(w * 0.1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: w * 0.22, height: w * 0.015, color: const Color(0xFFD9B26F)),
                  SizedBox(height: w * 0.08),
                  Expanded(
                    child: Text(
                      book.title,
                      maxLines: 4,
                      overflow: TextOverflow.fade,
                      style: AppText.display(size: w * 0.15).copyWith(height: 1.05),
                    ),
                  ),
                  Text(
                    book.author.toUpperCase(),
                    maxLines: 2,
                    style: AppText.body(
                      size: w * 0.065,
                      weight: FontWeight.w500,
                      color: const Color(0xFFCCD6E0),
                    ).copyWith(letterSpacing: w * 0.008),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
