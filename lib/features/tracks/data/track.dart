/// Mirrors `track_kind` in .brain/SCHEMA.md.
enum TrackKind { meditation, walk, sitSpot, soundscape, talk, lesson }

/// UI model for an audio track. Mirrors the `audio_tracks` table.
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.creatorName,
    required this.kind,
    required this.categorySlug,
    required this.coverAsset,
    required this.durationSec,
  });

  final String id;
  final String title;
  final String creatorName;
  final TrackKind kind;
  final String categorySlug;

  /// Local asset for now; becomes a cover_url once the backend exists.
  final String coverAsset;
  final int durationSec;

  int get durationMin => (durationSec / 60).round();
}
