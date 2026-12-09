import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass_bottom_nav.dart';
import 'photo_card.dart';

/// Themed placeholder used by tabs that are not built yet.
class TabPlaceholder extends StatelessWidget {
  const TabPlaceholder({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.imageAsset,
    required this.cardTitle,
    required this.cardSubtitle,
  });

  final String eyebrow;
  final String title;
  final String imageAsset;
  final String cardTitle;
  final String cardSubtitle;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          GlassBottomNav.barHeight + GlassBottomNav.margin * 2 +
              MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(eyebrow, style: AppText.sub()),
          const SizedBox(height: 4),
          Text(title, style: AppText.display()),
          const SizedBox(height: 20),
          PhotoCard(
            imageAsset: imageAsset,
            title: cardTitle,
            subtitle: cardSubtitle,
            height: 220,
          ),
        ],
      ),
    );
  }
}
