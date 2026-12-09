/// UI model for a journey. Mirrors the `journeys` table in .brain/SCHEMA.md.
class Journey {
  const Journey({
    required this.id,
    required this.title,
    required this.description,
    required this.coverAsset,
    required this.daysCount,
    required this.audioCount,
    required this.creatorName,
    this.isFeatured = false,
  });

  final String id;
  final String title;
  final String description;

  /// Local asset for now; becomes a cover_url once the backend exists.
  final String coverAsset;
  final int daysCount;
  final int audioCount;
  final String creatorName;
  final bool isFeatured;
}
