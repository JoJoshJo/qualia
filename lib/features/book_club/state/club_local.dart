import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../admin/data/moderation_repository.dart';
import '../../../core/format.dart';

import '../../../core/storage/prefs.dart';
import '../../auth/data/session.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/book_club_models.dart';
import '../data/club_rules.dart';

/// What the user did in the book club, kept on the phone until there's a
/// backend: their posts, likes, votes, blocks, reports and recommendations.
class ClubLocal {
  const ClubLocal({
    this.myPosts = const [],
    this.liked = const {},
    this.votes = const {},
    this.blocked = const {},
    this.reports = const [],
    this.recommendations = const [],
  });

  factory ClubLocal.fromJson(Map<String, Object?> j) => ClubLocal(
        myPosts: [
          for (final p in (j['myPosts'] as List? ?? const []))
            ThreadPost.fromJson((p as Map).cast<String, Object?>()),
        ],
        liked: {for (final id in (j['liked'] as List? ?? const [])) id as String},
        votes: (j['votes'] as Map? ?? const {}).cast<String, String>(),
        blocked: (j['blocked'] as Map? ?? const {}).cast<String, String>(),
        reports: [
          for (final r in (j['reports'] as List? ?? const []))
            ClubReport.fromJson((r as Map).cast<String, Object?>()),
        ],
        recommendations: [
          for (final r in (j['recommendations'] as List? ?? const []))
            BookRecommendation.fromJson((r as Map).cast<String, Object?>()),
        ],
      );

  final List<ThreadPost> myPosts;

  /// Post ids the user liked (`post_likes`).
  final Set<String> liked;

  /// Poll id → book id (`poll_votes`: one per user per poll).
  final Map<String, String> votes;

  /// Blocked member id → name (for the Blocked users list).
  final Map<String, String> blocked;
  final List<ClubReport> reports;
  final List<BookRecommendation> recommendations;

  ClubLocal copyWith({
    List<ThreadPost>? myPosts,
    Set<String>? liked,
    Map<String, String>? votes,
    Map<String, String>? blocked,
    List<ClubReport>? reports,
    List<BookRecommendation>? recommendations,
  }) =>
      ClubLocal(
        myPosts: myPosts ?? this.myPosts,
        liked: liked ?? this.liked,
        votes: votes ?? this.votes,
        blocked: blocked ?? this.blocked,
        reports: reports ?? this.reports,
        recommendations: recommendations ?? this.recommendations,
      );

  Map<String, Object?> toJson() => {
        'myPosts': [for (final p in myPosts) p.toJson()],
        'liked': [...liked],
        'votes': votes,
        'blocked': blocked,
        'reports': [for (final r in reports) r.toJson()],
        'recommendations': [for (final r in recommendations) r.toJson()],
      };
}

/// The signed-in user as a club member.
final clubMeProvider = Provider<ClubMember>((ref) {
  final s = ref.watch(sessionProvider);
  return ClubMember(id: s.user?.id ?? 'me', name: s.profile?.displayName ?? 'You');
});

class ClubLocalController extends Notifier<ClubLocal> {
  static const key = 'book_club.local';

  DateTime get _now => ref.read(clockProvider)();
  ClubMember get _me => ref.read(clubMeProvider);

  @override
  ClubLocal build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return const ClubLocal();
    try {
      return ClubLocal.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
    } catch (_) {
      return const ClubLocal();
    }
  }

  Future<void> _set(ClubLocal s) async {
    state = s;
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode(s.toJson()));
  }

  bool isMine(ThreadPost p) => p.author.id == _me.id;

  /// Posts in [thread]; [replyTo] makes it a reply (attached to the
  /// top-level post). Returns an error message, or null when posted.
  Future<String?> post(ClubThread thread, String body, {ThreadPost? replyTo, bool spoiler = false}) async {
    if (!thread.canPost) return 'This thread is locked.';
    await ref.read(moderationProvider.future);
    final suspended = suspensionOf(ref, _me.id);
    if (suspended != null) return suspended;
    final error = ClubRules.postError(body);
    if (error != null) return error;
    final now = _now;
    final p = ThreadPost(
      id: 'me-${now.microsecondsSinceEpoch}-${state.myPosts.length}',
      threadId: thread.id,
      author: _me,
      body: body.trim(),
      postedAt: now,
      parentId: replyTo == null ? null : ClubRules.rootOf(replyTo),
      spoiler: spoiler,
    );
    await _set(state.copyWith(myPosts: [...state.myPosts, p]));
    return null;
  }

  /// Own posts only. Marks the post as edited.
  Future<String?> edit(String postId, String body, {bool? spoiler}) async {
    final error = ClubRules.postError(body);
    if (error != null) return error;
    if (!state.myPosts.any((p) => p.id == postId && !p.deleted)) return 'You can only edit your own posts.';
    await _set(state.copyWith(myPosts: [
      for (final p in state.myPosts)
        p.id == postId ? p.copyWith(body: body.trim(), spoiler: spoiler, editedAt: _now) : p,
    ]));
    return null;
  }

  /// Own posts only. A reply is removed. A post leaves a placeholder that
  /// shows as "This post was deleted" only while other members' replies are
  /// under it (see [ClubRules.visible]); with none it's gone completely.
  Future<void> delete(String postId) async {
    await _set(state.copyWith(myPosts: [
      for (final p in state.myPosts)
        if (p.id != postId)
          p
        else if (!p.isReply)
          p.tombstone(),
    ]));
  }

  Future<void> toggleLike(String postId) async {
    final liked = {...state.liked};
    liked.contains(postId) ? liked.remove(postId) : liked.add(postId);
    await _set(state.copyWith(liked: liked));
  }

  /// One vote per poll; can change it until the vote closes.
  Future<bool> vote(BookPoll poll, String bookId) async {
    if (!ClubRules.isOpen(poll, _now)) return false;
    if (!poll.options.any((o) => o.id == bookId)) return false;
    await _set(state.copyWith(votes: {...state.votes, poll.id: bookId}));
    return true;
  }

  Future<void> block(ClubMember m) async {
    if (m.id == _me.id) return;
    await _set(state.copyWith(blocked: {...state.blocked, m.id: m.name}));
  }

  Future<void> unblock(String memberId) async =>
      _set(state.copyWith(blocked: {...state.blocked}..remove(memberId)));

  Future<void> report(ReportTarget target, String targetId, ReportReason reason, String details) async {
    await _set(state.copyWith(reports: [
      ...state.reports,
      ClubReport(target: target, targetId: targetId, reason: reason, details: details.trim(), createdAt: _now),
    ]));
  }

  /// Title and author required; the reason is optional.
  Future<bool> recommend({required String title, required String author, String reason = ''}) async {
    if (title.trim().isEmpty || author.trim().isEmpty) return false;
    await _set(state.copyWith(recommendations: [
      ...state.recommendations,
      BookRecommendation(title: title.trim(), author: author.trim(), reason: reason.trim(), createdAt: _now),
    ]));
    return true;
  }
}

final clubLocalProvider = NotifierProvider<ClubLocalController, ClubLocal>(ClubLocalController.new);

/// Why [memberId] can't post right now, or null (also while moderation
/// is still loading). Suspended members can still read, like and vote.
String? suspensionOf(Ref ref, String memberId) {
  final now = ref.read(clockProvider)();
  final admin = ref.read(moderationProvider).value;
  if (admin == null || !admin.isSuspended(memberId, now)) return null;
  final until = admin.suspended[memberId];
  return until == null
      ? 'Your account can\'t post in the book club.'
      : 'Your account can\'t post until ${Format.shortDate(until)}.';
}

/// The signed-in member's suspension message, or null when they can post.
final mySuspensionProvider = Provider<String?>((ref) {
  ref.watch(moderationProvider);
  return suspensionOf(ref, ref.watch(clubMeProvider).id);
});
