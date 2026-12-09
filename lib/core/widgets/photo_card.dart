import 'package:flutter/material.dart';

import '../motion/hero_cover.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';

/// Cover photo with a dark gradient at the bottom for text.
/// With [heroTag], the photo grows into the detail page.
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.imageAsset,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.height = 180,
    this.trailing,
    this.onTap,
    this.heroTag,
  });

  final String imageAsset;
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final double height;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Object? heroTag;

  static const _radius = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(imageAsset, fit: BoxFit.cover);
    return Semantics(
      button: onTap != null,
      label: title,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (heroTag != null)
              HeroCover(tag: heroTag!, borderRadius: _radius, child: image)
            else
              ClipRRect(borderRadius: _radius, child: image),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.photoScrim, borderRadius: _radius),
            ),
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
                        if (eyebrow != null) ...[
                          Text(eyebrow!, style: AppText.body(size: 12, color: AppColors.onPhotoSecondary)),
                          const SizedBox(height: 2),
                        ],
                        Text(title, style: AppText.display(size: 21, color: AppColors.onPhoto)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: AppText.body(size: 12, color: AppColors.onPhotoSecondary)),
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
              child: InkWell(onTap: onTap, borderRadius: _radius),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small round gold play button.
class GoldPlayIcon extends StatelessWidget {
  const GoldPlayIcon({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: context.colors.gold, shape: BoxShape.circle),
      child: Icon(Icons.play_arrow_rounded, color: context.colors.onAccent, size: size * 0.6),
    );
  }
}
