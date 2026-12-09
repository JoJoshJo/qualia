import 'package:flutter/material.dart';

import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';

/// Cover photo with a dark gradient at the bottom for text.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.imageAsset,
    required this.title,
    this.subtitle,
    this.height = 180,
    this.trailing,
    this.onTap,
  });

  final String imageAsset;
  final String title;
  final String? subtitle;
  final double height;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(24);
    return ClipRRect(
      borderRadius: shape,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(imageAsset, fit: BoxFit.cover),
            const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.photoScrim)),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: AppText.display(size: 20)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: AppText.sub()),
                        ],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, borderRadius: shape),
            ),
          ],
        ),
      ),
    );
  }
}
