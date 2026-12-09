import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../data/meditate_catalog.dart';

/// Photo tile for an ambient sound; the photo grows into the sound page.
class SoundTile extends StatelessWidget {
  const SoundTile({super.key, required this.sound, this.width = 120, this.height = 150});

  final AmbientSound sound;
  final double width;
  final double height;

  static const _radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${sound.name} sound',
      excludeSemantics: true,
      onTap: () => context.push(Routes.sound(sound.id)),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            HeroCover(
              tag: HeroTags.sound(sound.id),
              borderRadius: _radius,
              child: Image.asset(sound.imageAsset, fit: BoxFit.cover),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.photoScrim, borderRadius: _radius),
            ),
            Positioned(
              left: 12,
              bottom: 10,
              child: Text(
                sound.name,
                style: AppText.body(size: 14, weight: FontWeight.w600, color: AppColors.onPhoto),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: _radius,
                onTap: () => context.push(Routes.sound(sound.id)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
