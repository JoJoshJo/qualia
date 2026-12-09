/// Mirrors `books`. Covers are drawn in-app until real cover images exist.
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.whereToGet,
    this.coverStyle = 0,
  });

  final String id;
  final String title;
  final String author;
  final String description;
  final String whereToGet;

  /// Picks one of the drawn cover palettes.
  final int coverStyle;
}

/// Mirrors `threads`. Only admins create threads; members post in them.
class ClubThread {
  const ClubThread({
    required this.id,
    required this.title,
    required this.body,
    required this.authorName,
    required this.replyCount,
    required this.lastActivity,
    this.isPinned = false,
    this.isOpenDiscussion = false,
    this.isLocked = false,
    this.bookId,
  });

  final String id;
  final String title;
  final String body;
  final String authorName;
  final int replyCount;
  final DateTime lastActivity;
  final bool isPinned;
  final bool isOpenDiscussion;
  final bool isLocked;
  final String? bookId;
}

/// Mirrors `posts`.
class ThreadPost {
  const ThreadPost({
    required this.id,
    required this.threadId,
    required this.authorName,
    required this.body,
    required this.postedAt,
    this.likes = 0,
  });

  final String id;
  final String threadId;
  final String authorName;
  final String body;
  final DateTime postedAt;
  final int likes;
}

/// Mirrors `polls` + `poll_options` + vote counts.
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

  /// Votes per book id.
  final Map<String, int> votes;
  final DateTime closesAt;

  int get totalVotes => votes.values.fold(0, (a, b) => a + b);
}

class ClubMonth {
  const ClubMonth({required this.month, required this.book});

  final DateTime month;
  final Book book;
}
