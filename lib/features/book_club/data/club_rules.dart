import 'package:flutter/widgets.dart' show StringCharacters;

import 'book_club_models.dart';

/// A top-level post and its replies (one level deep, oldest first).
class PostNode {
  const PostNode(this.post, this.replies);

  final ThreadPost post;
  final List<ThreadPost> replies;
}

/// Book club rules, kept pure so they're easy to test.
abstract final class ClubRules {
  /// Posts are 1–1000 characters.
  static const maxPost = 1000;

  /// The character counter shows from here.
  static const counterFrom = 900;

  /// Replies shown before "Show N more replies".
  static const collapsedReplies = 2;

  static int length(String body) => body.trim().characters.length;

  /// Null when [body] can be posted.
  static String? postError(String body) {
    final n = length(body);
    if (n == 0) return 'Write something first.';
    if (n > maxPost) return 'Keep it to $maxPost characters.';
    return null;
  }

  static bool showCounter(String body) => length(body) >= counterFrom;

  // ── Votes ──────────────────────────────────────────────────────────────

  /// Votes can be cast or changed until the closing time.
  static bool isOpen(BookPoll p, DateTime now) => now.isBefore(p.closesAt);

  /// Everyone's votes, with the user's own (one per user) added.
  static Map<String, int> counts(BookPoll p, String? myVote) => {
        for (final o in p.options) o.id: (p.votes[o.id] ?? 0) + (myVote == o.id ? 1 : 0),
      };

  static int total(BookPoll p, String? myVote) =>
      counts(p, myVote).values.fold(0, (a, b) => a + b);

  /// 0–1 share of the vote for [bookId].
  static double share(BookPoll p, String? myVote, String bookId) {
    final t = total(p, myVote);
    return t == 0 ? 0 : (counts(p, myVote)[bookId] ?? 0) / t;
  }

  /// Whole percentages that always add up to 100 (largest remainder).
  static Map<String, int> percents(BookPoll p, String? myVote) {
    final c = counts(p, myVote);
    final t = c.values.fold(0, (a, b) => a + b);
    if (t == 0) return {for (final id in c.keys) id: 0};
    final raw = {for (final e in c.entries) e.key: e.value * 100 / t};
    final out = {for (final e in raw.entries) e.key: e.value.floor()};
    var left = 100 - out.values.fold(0, (a, b) => a + b);
    final byRemainder = raw.keys.toList()
      ..sort((a, b) => (raw[b]! - out[b]!).compareTo(raw[a]! - out[a]!));
    for (final id in byRemainder) {
      if (left == 0) break;
      out[id] = out[id]! + 1;
      left--;
    }
    return out;
  }

  /// Most votes wins; a tie goes to the option listed first.
  static Book winner(BookPoll p, String? myVote) {
    final c = counts(p, myVote);
    return p.options.reduce((best, o) => (c[o.id] ?? 0) > (c[best.id] ?? 0) ? o : best);
  }

  // ── Threads ────────────────────────────────────────────────────────────

  /// Drops posts by blocked members; deleted posts unless another member's
  /// reply is still under them (then they stay as a placeholder); and
  /// replies left without their post.
  static List<ThreadPost> visible(List<ThreadPost> posts, Set<String> blocked) {
    final unblocked = [for (final p in posts) if (!blocked.contains(p.author.id)) p];
    bool othersReplied(ThreadPost d) => unblocked.any(
        (r) => r.parentId == d.id && !r.deleted && r.author.id != d.author.id);
    final kept = [
      for (final p in unblocked)
        if (!p.deleted || (p.parentId == null && othersReplied(p))) p,
    ];
    final ids = {for (final p in kept) p.id};
    return [for (final p in kept) if (p.parentId == null || ids.contains(p.parentId)) p];
  }

  /// Replies are one level deep: replying to a reply attaches to its post.
  static String rootOf(ThreadPost target) => target.parentId ?? target.id;

  /// Top-level posts newest- or oldest-first, each with its replies oldest
  /// first underneath.
  static List<PostNode> nest(List<ThreadPost> posts, {required bool newestFirst}) {
    final byId = {for (final p in posts) p.id: p};
    String? root(ThreadPost p) {
      var cur = p;
      final seen = <String>{};
      while (cur.parentId != null) {
        if (!seen.add(cur.id)) return null;
        final parent = byId[cur.parentId];
        if (parent == null) return null;
        cur = parent;
      }
      return cur.id;
    }

    final replies = <String, List<ThreadPost>>{};
    final tops = <ThreadPost>[];
    for (final p in posts) {
      if (p.parentId == null) {
        tops.add(p);
      } else {
        final r = root(p);
        if (r != null) (replies[r] ??= []).add(p);
      }
    }
    tops.sort((a, b) => newestFirst ? b.postedAt.compareTo(a.postedAt) : a.postedAt.compareTo(b.postedAt));
    return [
      for (final t in tops)
        PostNode(t, (replies[t.id] ?? [])..sort((a, b) => a.postedAt.compareTo(b.postedAt))),
    ];
  }

  /// Replies to show: all when expanded, else the first [collapsedReplies].
  static List<ThreadPost> shownReplies(PostNode n, {required bool expanded}) =>
      expanded ? n.replies : n.replies.take(collapsedReplies).toList();

  /// How many are behind "Show N more replies".
  static int hiddenReplies(PostNode n, {required bool expanded}) =>
      expanded ? 0 : (n.replies.length - collapsedReplies).clamp(0, n.replies.length);
}
