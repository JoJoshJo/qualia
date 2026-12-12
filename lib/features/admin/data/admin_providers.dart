import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/data/club_admin_repository.dart';
import '../../book_club/state/club_local.dart';
import '../../breathing/data/practice_log.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../state/admin_controller.dart' show currentRoleProvider;
import 'admin_state.dart';
import 'moderation_repository.dart';
import 'roles.dart';

// What the admin and moderation screens read. All of it comes from the
// repositories; the user's own reports, posts and recommendations come
// from the club's local store until there's a server.

class QueueItem {
  const QueueItem(this.report, this.status);

  final QueuedReport report;
  final ReportStatus status;
}

/// Everyone's reports (other members' + the user's own), newest first.
final reportQueueProvider = FutureProvider<List<QueueItem>>((ref) async {
  final now = ref.watch(clockProvider)();
  final me = ref.watch(clubMeProvider);
  final mine = ref.watch(clubLocalProvider.select((s) => s.reports));
  final status = (await ref.watch(moderationProvider.future)).reportStatus;
  final all = [
    ...await ref.watch(moderationRepositoryProvider).getReports(now),
    for (final r in mine)
      QueuedReport(
        id: 'mine-${r.createdAt.microsecondsSinceEpoch}',
        reporter: me,
        target: r.target,
        targetId: r.targetId,
        reason: r.reason,
        details: r.details,
        createdAt: r.createdAt,
      ),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return [for (final r in all) QueueItem(r, status[r.id] ?? ReportStatus.open)];
});

/// 0 until the queue has loaded.
final openReportCountProvider = Provider<int>(
  (ref) => (ref.watch(reportQueueProvider).value ?? const []).where((r) => r.status == ReportStatus.open).length,
);

/// A post with its thread and, for a reply, the post it answers.
typedef PostContext = ({ClubThread thread, ThreadPost post, ThreadPost? parent});

/// Every post in every thread (including the user's own), by id.
final allPostsProvider = FutureProvider<Map<String, PostContext>>((ref) async {
  final repo = ref.watch(bookClubRepositoryProvider);
  final mine = ref.watch(clubLocalProvider.select((s) => s.myPosts));
  final out = <String, PostContext>{};
  for (final t in await ref.watch(threadsProvider.future)) {
    final posts = [...await repo.getPosts(t.id), for (final p in mine) if (p.threadId == t.id) p];
    final byId = {for (final p in posts) p.id: p};
    for (final p in posts) {
      out[p.id] = (thread: t, post: p, parent: p.parentId == null ? null : byId[p.parentId]);
    }
  }
  return out;
});

class MemberInfo {
  const MemberInfo(this.member, this.role, this.suspended, this.until);

  final ClubMember member;
  final UserRole role;
  final bool suspended;

  /// Null with [suspended] = permanent.
  final DateTime? until;
}

/// The club's members plus the signed-in user.
final membersProvider = FutureProvider<List<MemberInfo>>((ref) async {
  final now = ref.watch(clockProvider)();
  final me = ref.watch(clubMeProvider);
  final myRole = ref.watch(currentRoleProvider);
  final mod = await ref.watch(moderationProvider.future);
  final others = await ref.watch(moderationRepositoryProvider).getMembers();
  return [
    for (final m in [...others, me])
      MemberInfo(m, m.id == me.id ? myRole : mod.roleOf(m), mod.isSuspended(m.id, now), mod.suspended[m.id]),
  ];
});

/// A recommendation from a member with its admin status.
class AdminRec {
  const AdminRec(this.id, this.from, this.rec, this.status);

  final String id;
  final ClubMember from;
  final BookRecommendation rec;
  final RecStatus status;
}

/// Members' recommendations (others' + the user's own), newest first.
final allRecommendationsProvider = FutureProvider<List<AdminRec>>((ref) async {
  final me = ref.watch(clubMeProvider);
  final mine = ref.watch(clubLocalProvider.select((s) => s.recommendations));
  final status = (await ref.watch(clubAdminProvider.future)).recStatus;
  final others = await ref.watch(moderationRepositoryProvider).getRecommendations();
  String myId(BookRecommendation r) => 'mine-${r.createdAt.microsecondsSinceEpoch}';
  return [
    for (final (id, from, rec) in others) AdminRec(id, from, rec, status[id] ?? RecStatus.fresh),
    for (final r in mine) AdminRec(myId(r), me, r, status[myId(r)] ?? RecStatus.fresh),
  ]..sort((a, b) => b.rec.createdAt.compareTo(a.rec.createdAt));
});

typedef AdminStats = ({int members, int plays, int posts, int openReports});

/// The last 7 days. Plays: Stan's audio and episodes from the practice
/// log (this phone, for now). Posts: every visible club post.
final adminStatsProvider = FutureProvider<AdminStats>((ref) async {
  final now = ref.watch(clockProvider)();
  final since = now.subtract(const Duration(days: 7));
  final sessions = ref.watch(practiceSessionsProvider);
  final posts = await ref.watch(allPostsProvider.future);
  final removed = (await ref.watch(moderationProvider.future)).removedPosts;
  final members = await ref.watch(membersProvider.future);
  final reports = await ref.watch(reportQueueProvider.future);
  return (
    members: members.length,
    plays: sessions.where((s) => (s.type == 'audio' || s.type == 'episode') && s.date.isAfter(since)).length,
    posts: posts.values
        .where((p) => !p.post.deleted && !removed.contains(p.post.id) && p.post.postedAt.isAfter(since))
        .length,
    openReports: reports.where((r) => r.status == ReportStatus.open).length,
  );
});
