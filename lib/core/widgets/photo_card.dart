import 'package:flutter/material.dart';

import '../media.dart';
import '../motion/hero_cover.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';
import 'frost.dart';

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
    this.pills = const [],
  });

  /// Asset or phone file; null shows a gold blob.
  final String? imageAsset;
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final double height;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Object? heroTag;

  /// Small frosted facts on the photo, top left (e.g. category, length).
  final List<String> pills;

  static const _radius = BorderRadius.all(Radius.circular(24));

  @override
  Widget build(BuildContext context) {
    final image = CoverImage(imageAsset);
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
                          Text(
                            eyebrow!,
                            style: AppText.body(size: 12, color: AppColors.onPhotoSecondary),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(title, style: AppText.display(size: 21, color: AppColors.onPhoto)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppText.body(size: 12, color: AppColors.onPhotoSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Placeholder; the real one sits above the tap layer below.
                  if (trailing != null)
                    ExcludeSemantics(child: Visibility.maintain(visible: false, child: trailing!)),
                ],
              ),
            ),
            if (pills.isNotEmpty)
              Positioned(
                left: 14,
                top: 14,
                right: 14,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in pills)
                      Frost.onPhoto(
                        child: Text(
                          p,
                          style: AppText.body(size: 11, weight: FontWeight.w500, color: AppColors.onPhoto),
                        ),
                      ),
                  ],
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap, borderRadius: _radius),
            ),
            if (trailing != null) Positioned(right: 16, bottom: 14, child: trailing!),
          ],
        ),
      ),
    );
  }
}

/// Small round gold play button.
class GoldPlayIcon extends StatelessWidget {
  const GoldPlayIcon({super.key, this.size = 40, this.onTap, this.label = 'Play'});

  final double size;

  /// Without it, the icon is decoration inside a tappable card.
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final icon = _icon(context);
    if (onTap == null) return icon;
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Bigger touch target than the 40 px circle.
        child: Padding(padding: const EdgeInsets.all(4), child: icon),
      ),
    );
  }

  Widget _icon(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: context.colors.gold, shape: BoxShape.circle),
      child: Icon(Icons.play_arrow_rounded, color: context.colors.onAccent, size: size * 0.6),
    );
  }
}
