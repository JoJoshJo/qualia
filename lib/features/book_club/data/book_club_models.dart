/// Book club data (SCHEMA "Book club" and "Moderation"). Mock + on-device
/// for now; each class mirrors a table.
library;

/// A "Where to get it" link (bookshop, library, audiobook).
class BookLink {
  const BookLink(this.label, this.url);

  final String label;
  final String url;
}

/// Mirrors `books`. Covers are drawn in-app until real cover images exist.
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.whereToGet,
    this.links = const [],
    this.coverStyle = 0,
  });

  final String id;
  final String title;
  final String author;
  final String description;

  /// One-line hint, e.g. "Any bookshop, library or audiobook app".
  final String whereToGet;

  /// `buy_url` and friends; open in the browser.
  final List<BookLink> links;

  /// Picks one of the drawn cover palettes.
  final int coverStyle;
}

/// Mirrors `club_months`, plus the month's reading schedule.
class ClubMonth {
  const ClubMonth({required this.month, required this.book, this.weeks = const []});

  final DateTime month;
  final Book book;

  /// Chapters per week, e.g. ["1–5", "6–10", "11–14", "15–18"].
  final List<String> weeks;

  /// 1-based week of the month for [now] (days 1–7 = week 1), capped.
  int weekOf(DateTime now) {
    if (weeks.isEmpty) return 0;
    final w = (now.day - 1) ~/ 7 + 1;
    return w.clamp(1, weeks.length);
  }

  /// "Week 2 of 4 · chapters 6–10".
  String? scheduleLine(DateTime now) {
    final w = weekOf(now);
    if (w == 0) return null;
    return 'Week $w of ${weeks.length} · chapters ${weeks[w - 1]}';
  }
}

/// A member as shown next to posts. Mirrors `profiles` (public bits).
class ClubMember {
  const ClubMember({required this.id, required this.name, this.isAdmin = false});

  final String id;
  final String name;
  final bool isAdmin;
}

/// Mirrors `threads`. Only admins create threads; members post in them.
class ClubThread {
  const ClubThread({
    required this.id,
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
    this.isPinned = false,
    this.isOpenDiscussion = false,
    this.isLocked = false,
    this.bookId,
  });

  final String id;
  final String title;

  /// The admin's original post.
  final String body;
  final ClubMember author;
  final DateTime createdAt;
  final bool isPinned;
  final bool isOpenDiscussion;
  final bool isLocked;
  final String? bookId;

  /// In a locked thread nobody posts.
  bool get canPost => !isLocked;
}

/// Mirrors `posts`. [parentId] makes it a reply (one level deep).
class ThreadPost {
  const ThreadPost({
    required this.id,
    required this.threadId,
    required this.author,
    required this.body,
    required this.postedAt,
    this.parentId,
    this.likes = 0,
    this.spoiler = false,
    this.editedAt,
    this.deleted = false,
  });

  factory ThreadPost.fromJson(Map<String, Object?> j) => ThreadPost(
        id: j['id']! as String,
        threadId: j['threadId']! as String,
        author: ClubMember(id: j['authorId']! as String, name: j['authorName']! as String),
        body: j['body']! as String,
        postedAt: DateTime.parse(j['postedAt']! as String),
        parentId: j['parentId'] as String?,
        likes: (j['likes'] as int?) ?? 0,
        spoiler: (j['spoiler'] as bool?) ?? false,
        editedAt: j['editedAt'] == null ? null : DateTime.parse(j['editedAt']! as String),
        deleted: (j['deleted'] as bool?) ?? false,
      );

  final String id;
  final String threadId;
  final ClubMember author;
  final String body;
  final DateTime postedAt;
  final String? parentId;

  /// Everyone else's likes (the user's own like is added on top).
  final int likes;
  final bool spoiler;
  final DateTime? editedAt;

  /// Deleted by its author but kept as "This post was deleted" because
  /// other members replied to it. Body is cleared.
  final bool deleted;

  bool get isReply => parentId != null;
  bool get edited => editedAt != null;

  ThreadPost copyWith({String? body, bool? spoiler, DateTime? editedAt, int? likes}) => ThreadPost(
        id: id,
        threadId: threadId,
        author: author,
        body: body ?? this.body,
        postedAt: postedAt,
        parentId: parentId,
        likes: likes ?? this.likes,
        spoiler: spoiler ?? this.spoiler,
        editedAt: editedAt ?? this.editedAt,
        deleted: deleted,
      );

  /// The placeholder left behind: no text, no likes, not a spoiler.
  ThreadPost tombstone() => ThreadPost(
        id: id,
        threadId: threadId,
        author: author,
        body: '',
        postedAt: postedAt,
        parentId: parentId,
        deleted: true,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'threadId': threadId,
        'authorId': author.id,
        'authorName': author.name,
        'body': body,
        'postedAt': postedAt.toIso8601String(),
        'parentId': parentId,
        'likes': likes,
        'spoiler': spoiler,
        'editedAt': editedAt?.toIso8601String(),
        'deleted': deleted,
      };
}

/// Mirrors `polls` + `poll_options` + everyone else's vote counts.
class BookPoll {
  const BookPoll({
    required this.id,
    required this.title,
    required this.options,
    required this.votes,
    required this.closesAt,
  });

  final String id;
  final String title;
  final List<Book> options;

  /// Other members' votes per book id (the user's vote is added on top).
  final Map<String, int> votes;
  final DateTime closesAt;

  int get totalVotes => votes.values.fold(0, (a, b) => a + b);
}

enum ReportReason {
  spam('Spam'),
  harassment('Harassment'),
  hate('Hate'),
  spoilers('Spoilers not marked'),
  inappropriate('Inappropriate'),
  other('Other');

  const ReportReason(this.label);
  final String label;
}

enum ReportTarget { post, profile }

/// Mirrors `reports` (status starts as "open").
class ClubReport {
  const ClubReport({
    required this.target,
    required this.targetId,
    required this.reason,
    required this.details,
    required this.createdAt,
  });

  factory ClubReport.fromJson(Map<String, Object?> j) => ClubReport(
        target: ReportTarget.values.byName(j['target']! as String),
        targetId: j['targetId']! as String,
        reason: ReportReason.values.byName(j['reason']! as String),
        details: j['details']! as String,
        createdAt: DateTime.parse(j['createdAt']! as String),
      );

  final ReportTarget target;

  /// Post id or member id.
  final String targetId;
  final ReportReason reason;
  final String details;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'target': target.name,
        'targetId': targetId,
        'reason': reason.name,
        'details': details,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Mirrors `book_recommendations` (status "new").
class BookRecommendation {
  const BookRecommendation({
    required this.title,
    required this.author,
    required this.reason,
    required this.createdAt,
  });

  factory BookRecommendation.fromJson(Map<String, Object?> j) => BookRecommendation(
        title: j['title']! as String,
        author: j['author']! as String,
        reason: j['reason']! as String,
        createdAt: DateTime.parse(j['createdAt']! as String),
      );

  final String title;
  final String author;
  final String reason;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'title': title,
        'author': author,
        'reason': reason,
        'createdAt': createdAt.toIso8601String(),
      };
}
