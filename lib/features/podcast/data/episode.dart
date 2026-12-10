/// The show header. Comes from the RSS channel later.
class PodcastShow {
  const PodcastShow({required this.title, required this.description, required this.coverAsset});

  final String title;
  final String description;
  final String coverAsset;
}

/// One podcast episode. Mirrors `podcast_episodes` in .brain/SCHEMA.md.
class Episode {
  const Episode({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.imageAsset,
    required this.durationSec,
    required this.publishedAt,
    required this.audioAsset,
  });

  /// RSS guid.
  final String id;
  final int number;
  final String title;
  final String description;

  /// Local asset for now; image_url from the feed later.
  final String imageAsset;
  final int durationSec;
  final DateTime publishedAt;

  /// Bundled asset for now; audio_url from the feed later.
  final String audioAsset;
}
