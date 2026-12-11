import 'dart:ui';

import '../../../mock/mock_assets.dart';

/// Ambient sounds and breathing patterns are bundled in the app
/// (no table needed, see SCHEMA.md → Meditate).
class AmbientSound {
  const AmbientSound({
    required this.id,
    required this.name,
    required this.description,
    required this.tint,
    this.imageAsset,
  });

  final String id;
  final String name;
  final String description;

  /// Photo, if there is one; otherwise the tile is drawn from [tint].
  final String? imageAsset;

  /// Two colours for drawn art (top → bottom).
  final List<Color> tint;

  /// Seamless loop in assets/audio/sounds/.
  String get audioAsset => 'assets/audio/sounds/$id.m4a';
}

abstract final class MeditateCatalog {
  static const sounds = <AmbientSound>[
    AmbientSound(
      id: 'rain',
      tint: [Color(0xFF3B5470), Color(0xFF16222F)],
      name: 'Rain',
      imageAsset: Photos.soundscapeRain,
      description: 'Steady rain on leaves and rooftops.',
    ),
    AmbientSound(
      id: 'ocean',
      tint: [Color(0xFF35577A), Color(0xFF122033)],
      name: 'Ocean',
      imageAsset: Photos.soundscapeOcean,
      description: 'Slow waves rolling onto the shore.',
    ),
    AmbientSound(
      id: 'forest',
      tint: [Color(0xFF3D5A47), Color(0xFF15231B)],
      name: 'Forest',
      imageAsset: Photos.soundscapeForest,
      description: 'Birdsong and wind through the trees.',
    ),
    AmbientSound(
      id: 'night',
      tint: [Color(0xFF2B3A5C), Color(0xFF0E1525)],
      name: 'Night',
      imageAsset: Photos.soundscapeNight,
      description: 'Crickets and a quiet, open sky.',
    ),
    AmbientSound(
      id: 'fire',
      tint: [Color(0xFFB0683A), Color(0xFF2A1610)],
      name: 'Fire',
      description: 'A small campfire, crackling softly.',
    ),
    AmbientSound(
      id: 'wind',
      tint: [Color(0xFF8DA2B5), Color(0xFF2E4459)],
      name: 'Wind',
      description: 'A soft breeze through the leaves.',
    ),
  ];

  static AmbientSound? sound(String id) => sounds.where((s) => s.id == id).firstOrNull;
}
