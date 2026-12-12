/// Book club data (SCHEMA "Book club" and "Moderation"). Mock + on-device
/// for now; each class mirrors a table.
library;

/// A "Where to get it" link (bookshop, library, audiobook).
class BookLink {
  const BookLink(this.label, this.url);

  factory BookLink.fromJson(Map<String, Object?> j) => BookLink(j['label']! as String, j['url']! as String);

  final String label;
  final String url;

  Map<String, Object?> toJson() => {'label': label, 'url': url};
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
    this.coverPath,
  });

  factory Book.fromJson(Map<String, Object?> j) => Book(
        id: j['id']! as String,
        title: j['title']! as String,
        author: j['author']! as String,
        description: (j['description'] as String?) ?? '',
        whereToGet: (j['whereToGet'] as String?) ?? '',
        links: [for (final l in (j['links'] as List?) ?? const []) BookLink.fromJson((l as Map).cast())],
        coverStyle: (j['coverStyle'] as int?) ?? 0,
        coverPath: j['coverPath'] as String?,
      );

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

  /// A cover photo (asset or phone file); drawn cover when null.
  final String? coverPath;

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'description': description,
        'whereToGet': whereToGet,
        'links': [for (final l in links) l.toJson()],
        'coverStyle': coverStyle,
        'coverPath': coverPath,
      };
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

  factory ClubThread.fromJson(Map<String, Object?> j) => ClubThread(
        id: j['id']! as String,
        title: j['title']! as String,
        body: j['body']! as String,
        author: ClubMember(id: j['authorId']! as String, name: j['authorName']! as String, isAdmin: true),
        createdAt: DateTime.parse(j['createdAt']! as String),
        isPinned: (j['isPinned'] as bool?) ?? false,
        isOpenDiscussion: (j['isOpenDiscussion'] as bool?) ?? false,
        isLocked: (j['isLocked'] as bool?) ?? false,
        bookId: j['bookId'] as String?,
      );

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

  ClubThread copyWith({bool? isPinned, bool? isLocked}) => ClubThread(
        id: id,
        title: title,
        body: body,
        author: author,
        createdAt: createdAt,
        isPinned: isPinned ?? this.isPinned,
        isOpenDiscussion: isOpenDiscussion,
        isLocked: isLocked ?? this.isLocked,
        bookId: bookId,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'authorId': author.id,
        'authorName': author.name,
        'createdAt': createdAt.toIso8601String(),
        'isPinned': isPinned,
        'isOpenDiscussion': isOpenDiscussion,
        'isLocked': isLocked,
        'bookId': bookId,
      };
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
    this.removed = false,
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

  /// Removed by a moderator (always with [deleted]).
  final bool removed;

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
  ThreadPost tombstone({bool removed = false}) => ThreadPost(
        id: id,
        threadId: threadId,
        author: author,
        body: '',
        postedAt: postedAt,
        parentId: parentId,
        deleted: true,
        removed: removed,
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

  factory BookPoll.fromJson(Map<String, Object?> j) => BookPoll(
        id: j['id']! as String,
        title: j['title']! as String,
        options: [for (final b in j['options']! as List) Book.fromJson((b as Map).cast())],
        votes: (j['votes']! as Map).cast<String, int>(),
        closesAt: DateTime.parse(j['closesAt']! as String),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'options': [for (final b in options) b.toJson()],
        'votes': votes,
        'closesAt': closesAt.toIso8601String(),
      };

  BookPoll closedAt(DateTime at) => BookPoll(id: id, title: title, options: options, votes: votes, closesAt: at);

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

/// A report as moderators see it in the queue: who sent it, about what.
class QueuedReport {
  const QueuedReport({
    required this.id,
    required this.reporter,
    required this.target,
    required this.targetId,
    required this.reason,
    required this.details,
    required this.createdAt,
  });

  final String id;
  final ClubMember reporter;
  final ReportTarget target;
  final String targetId;
  final ReportReason reason;
  final String details;
  final DateTime createdAt;
}
