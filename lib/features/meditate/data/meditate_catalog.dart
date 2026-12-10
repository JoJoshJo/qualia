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

class BreathingPattern {
  const BreathingPattern({required this.id, required this.name, required this.steps, required this.description});

  final String id;
  final String name;

  /// Seconds for inhale, hold, exhale, hold (0 = skip).
  final List<int> steps;
  final String description;

  String get rhythm => steps.where((s) => s > 0).join('-');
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

  static const breathing = <BreathingPattern>[
    BreathingPattern(
      id: 'box',
      name: 'Box breathing',
      steps: [4, 4, 4, 4],
      description: 'Even and steady. Good for focus.',
    ),
    BreathingPattern(
      id: '478',
      name: '4-7-8',
      steps: [4, 7, 8, 0],
      description: 'A long exhale to wind down for sleep.',
    ),
    BreathingPattern(
      id: 'calm',
      name: 'Calm',
      steps: [4, 0, 6, 0],
      description: 'Breathe out longer than in to settle stress.',
    ),
  ];

  static AmbientSound? sound(String id) => sounds.where((s) => s.id == id).firstOrNull;
}
