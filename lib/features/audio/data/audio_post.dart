/// Mirrors `audio_category` in .brain/SCHEMA.md.
enum AudioCategory {
  meditation('Meditation'),
  talk('Talk'),
  sleep('Sleep'),
  breathing('Breathing'),
  other('Other');

  const AudioCategory(this.label);
  final String label;
}

/// One of Stan's audio posts. Mirrors `audio_posts`.
class AudioPost {
  const AudioPost({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.coverAsset,
    required this.durationSec,
    required this.publishedAt,
    required this.audioAsset,
    this.authorName = 'Stan',
  });

  final String id;
  final String title;
  final String description;
  final AudioCategory category;

  /// Local asset for now; cover_path in Storage later.
  final String coverAsset;
  final int durationSec;
  final DateTime publishedAt;
  final String authorName;

  /// Bundled asset for now; audio_path in Storage later.
  final String audioAsset;
}
