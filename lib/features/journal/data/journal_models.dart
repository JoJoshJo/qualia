enum Mood {
  calm('Calm'),
  grateful('Grateful'),
  tired('Tired'),
  anxious('Anxious'),
  hopeful('Hopeful');

  const Mood(this.label);
  final String label;

  static Mood? byName(String? name) => Mood.values.where((m) => m.name == name).firstOrNull;
}

/// A private journal entry, kept only on this phone.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.body = '',
    this.mood,
    this.prompt,
    this.sessionId,
    this.sessionLabel,
  });

  factory JournalEntry.fromJson(Map<String, Object?> j) => JournalEntry(
        id: j['id']! as String,
        createdAt: DateTime.parse(j['createdAt']! as String),
        updatedAt: DateTime.parse(j['updatedAt']! as String),
        body: (j['body'] as String?) ?? '',
        mood: Mood.byName(j['mood'] as String?),
        prompt: j['prompt'] as String?,
        sessionId: j['sessionId'] as String?,
        sessionLabel: j['sessionLabel'] as String?,
      );

  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String body;
  final Mood? mood;

  /// The gentle question it was written to, if any.
  final String? prompt;

  /// The practice session it was written after ([PracticeSession.id]).
  final String? sessionId;

  /// "Box breathing · 5 min", shown on the entry.
  final String? sessionLabel;

  /// Nothing worth keeping: no text and no mood.
  bool get isBlank => body.trim().isEmpty && mood == null;

  /// First non-empty line, for the list.
  String get firstLine =>
      body.split('\n').map((l) => l.trim()).firstWhere((l) => l.isNotEmpty, orElse: () => '');

  JournalEntry copyWith({String? body, Mood? mood, bool clearMood = false, DateTime? updatedAt}) =>
      JournalEntry(
        id: id,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        body: body ?? this.body,
        mood: clearMood ? null : (mood ?? this.mood),
        prompt: prompt,
        sessionId: sessionId,
        sessionLabel: sessionLabel,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'body': body,
        'mood': mood?.name,
        'prompt': prompt,
        'sessionId': sessionId,
        'sessionLabel': sessionLabel,
      };
}
