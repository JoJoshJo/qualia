import '../../../mock/mock_assets.dart';

/// Ambient sounds and breathing patterns are bundled in the app
/// (no table needed, see SCHEMA.md → Meditate).
class AmbientSound {
  const AmbientSound({
    required this.id,
    required this.name,
    required this.imageAsset,
    required this.description,
  });

  final String id;
  final String name;
  final String imageAsset;
  final String description;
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
      name: 'Rain',
      imageAsset: Photos.soundscapeRain,
      description: 'Steady rain on leaves and rooftops.',
    ),
    AmbientSound(
      id: 'ocean',
      name: 'Ocean',
      imageAsset: Photos.soundscapeOcean,
      description: 'Slow waves rolling onto the shore.',
    ),
    AmbientSound(
      id: 'forest',
      name: 'Forest',
      imageAsset: Photos.soundscapeForest,
      description: 'Birdsong and wind through the trees.',
    ),
    AmbientSound(
      id: 'night',
      name: 'Night',
      imageAsset: Photos.soundscapeNight,
      description: 'Crickets and a quiet, open sky.',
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
