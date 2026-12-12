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
    this.isDraft = false,
  });

  factory AudioPost.fromJson(Map<String, Object?> j) => AudioPost(
        id: j['id']! as String,
        title: j['title']! as String,
        description: j['description']! as String,
        category: AudioCategory.values.byName(j['category']! as String),
        coverAsset: j['cover'] as String?,
        durationSec: j['durationSec']! as int,
        publishedAt: DateTime.parse(j['publishedAt']! as String),
        audioAsset: j['audio']! as String,
        authorName: (j['authorName'] as String?) ?? 'Stan',
        isDraft: (j['isDraft'] as bool?) ?? false,
      );

  final String id;
  final String title;
  final String description;
  final AudioCategory category;

  /// Asset or a file on the phone for now; cover_path in Storage later.
  /// None: a gold blob is shown instead.
  final String? coverAsset;
  final int durationSec;
  final DateTime publishedAt;
  final String authorName;

  /// Bundled asset or a file on the phone; audio_path in Storage later.
  final String audioAsset;

  /// Status `draft` (admins only see it); otherwise published. For a draft
  /// [publishedAt] is when it was last saved.
  final bool isDraft;

  AudioPost copyWith({
    String? title,
    String? description,
    AudioCategory? category,
    String? coverAsset,
    bool clearCover = false,
    int? durationSec,
    DateTime? publishedAt,
    String? audioAsset,
    bool? isDraft,
  }) =>
      AudioPost(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        coverAsset: clearCover ? null : (coverAsset ?? this.coverAsset),
        durationSec: durationSec ?? this.durationSec,
        publishedAt: publishedAt ?? this.publishedAt,
        audioAsset: audioAsset ?? this.audioAsset,
        authorName: authorName,
        isDraft: isDraft ?? this.isDraft,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'cover': coverAsset,
        'durationSec': durationSec,
        'publishedAt': publishedAt.toIso8601String(),
        'audio': audioAsset,
        'authorName': authorName,
        'isDraft': isDraft,
      };
}
