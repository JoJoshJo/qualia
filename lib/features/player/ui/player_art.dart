import 'package:flutter/material.dart';

import '../../../core/media.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/widgets/gold_blob.dart';
import '../data/playable.dart';

/// Cover image, or the breathing gold blob for guided practice.
/// Wrapped in a Hero so it flies between mini player, detail and player.
class PlayerArt extends StatelessWidget {
  const PlayerArt({
    super.key,
    required this.track,
    required this.size,
    required this.heroTag,
    this.playing = false,
    this.radius = 28,
  });

  final Playable track;
  final double size;
  final Object heroTag;

  /// The blob only breathes while audio plays (and never with reduce motion).
  final bool playing;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final art = track.artAsset;
    if (track.showBlob || art == null) {
      return SizedBox.square(
        dimension: size,
        child: HeroCover(
          tag: heroTag,
          clip: false,
          child: Center(child: GoldBlob(size: size, breathe: playing)),
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: HeroCover(
        tag: heroTag,
        borderRadius: BorderRadius.circular(radius),
        child: CoverImage(art),
      ),
    );
  }
}
