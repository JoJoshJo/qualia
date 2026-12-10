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
              child: SoundArt(sound: sound),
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

/// A sound's photo, or a drawn gradient with its icon when there's no photo.
class SoundArt extends StatelessWidget {
  const SoundArt({super.key, required this.sound});

  final AmbientSound sound;

  static IconData iconFor(String id) => switch (id) {
        'rain' => Icons.water_drop_outlined,
        'ocean' => Icons.waves_rounded,
        'forest' => Icons.forest_outlined,
        'night' => Icons.nightlight_outlined,
        'fire' => Icons.local_fire_department_outlined,
        'wind' => Icons.air_rounded,
        _ => Icons.graphic_eq_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final photo = sound.imageAsset;
    if (photo != null) return Image.asset(photo, fit: BoxFit.cover);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sound.tint,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) => Align(
          alignment: const Alignment(0, -0.2),
          child: Icon(
            iconFor(sound.id),
            size: c.biggest.shortestSide * 0.32,
            color: AppColors.cream.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}
