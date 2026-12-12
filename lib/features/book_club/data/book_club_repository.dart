import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_book_club.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../../admin/data/moderation_repository.dart';
import '../state/club_local.dart';
import 'book_club_models.dart';
import 'club_admin_repository.dart';
import 'club_rules.dart';

abstract interface class BookClubRepository {
  Future<ClubMonth> getCurrentMonth();

  /// Open discussion on top, then pinned announcements, then newest.
  Future<List<ClubThread>> getThreads();
  Future<ClubThread?> getThread(String id);
  Future<List<ThreadPost>> getPosts(String threadId);
  Future<BookPoll?> getActivePoll();
  Future<Book?> getBook(String id);
}

class MockBookClubRepository implements BookClubRepository {
  const MockBookClubRepository({this.now = DateTime.now});

  final DateTime Function() now;

  @override
  Future<ClubMonth> getCurrentMonth() async {
    final n = now();
    return ClubMonth(month: DateTime(n.year, n.month), book: mockCurrentBook, weeks: mockReadingWeeks);
  }

  @override
  Future<List<ClubThread>> getThreads() async => [...mockThreads]..sort((a, b) {
        int rank(ClubThread t) => t.isOpenDiscussion ? 0 : (t.isPinned ? 1 : 2);
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : b.createdAt.compareTo(a.createdAt);
      });

  @override
  Future<ClubThread?> getThread(String id) async =>
      mockThreads.where((t) => t.id == id).firstOrNull;

  @override
  Future<List<ThreadPost>> getPosts(String threadId) async =>
      [for (final p in mockThreadPosts) if (p.threadId == threadId) p]
        ..sort((a, b) => a.postedAt.compareTo(b.postedAt));

  @override
  Future<BookPoll?> getActivePoll() async => mockActivePoll(now());

  @override
  Future<Book?> getBook(String id) async => mockBooks.where((b) => b.id == id).firstOrNull;
}

final bookClubRepositoryProvider = Provider<BookClubRepository>(
  (ref) => MockBookClubRepository(now: ref.watch(clockProvider)),
);

/// This month's book: set in the admin, or the repository's.
final clubMonthProvider = FutureProvider<ClubMonth>((ref) async {
  final set = (await ref.watch(clubAdminProvider.future)).month;
  return set ?? await ref.watch(bookClubRepositoryProvider).getCurrentMonth();
});

/// Threads with the admin's new threads, deletions and pin/lock changes.
final threadsProvider = FutureProvider<List<ClubThread>>((ref) async {
  final admin = await ref.watch(clubAdminProvider.future);
  return admin.applyThreads(await ref.watch(bookClubRepositoryProvider).getThreads());
});

final threadProvider = FutureProvider.family<ClubThread?, String>(
  (ref, id) async => (await ref.watch(threadsProvider.future)).where((t) => t.id == id).firstOrNull,
);

final threadPostsProvider = FutureProvider.family<List<ThreadPost>, String>(
  (ref, id) => ref.watch(bookClubRepositoryProvider).getPosts(id),
);

/// The vote: opened or closed in the admin, or the repository's.
final activePollProvider = FutureProvider<BookPoll?>((ref) async {
  final admin = await ref.watch(clubAdminProvider.future);
  if (admin.pollSet) return admin.poll;
  return ref.watch(bookClubRepositoryProvider).getActivePoll();
});

final bookProvider = FutureProvider.family<Book?, String>(
  (ref, id) => ref.watch(bookClubRepositoryProvider).getBook(id),
);

/// A thread's posts as the user sees them: everyone's plus their own,
/// blocked members hidden, their own like counted.
final threadViewProvider = Provider.family<AsyncValue<List<ThreadPost>>, String>((ref, id) {
  final local = ref.watch(clubLocalProvider);
  final removed = ref.watch(moderationProvider).value?.removedPosts ?? const <String>{};
  return ref.watch(threadPostsProvider(id)).whenData((posts) {
    final all = [
      for (final p in [...posts, for (final p in local.myPosts) if (p.threadId == id) p])
        removed.contains(p.id) ? p.tombstone(removed: true) : p,
    ];
    return [
      for (final p in ClubRules.visible(all, local.blocked.keys.toSet()))
        local.liked.contains(p.id) ? p.copyWith(likes: p.likes + 1) : p,
    ];
  });
});

/// Reply count and last activity for the threads list.
final threadStatsProvider = Provider.family<({int replies, DateTime? last}), String>((ref, id) {
  final posts = ref.watch(threadViewProvider(id)).value ?? const [];
  DateTime? last;
  for (final p in posts) {
    final t = p.postedAt;
    if (last == null || t.isAfter(last)) last = t;
  }
  return (replies: posts.where((p) => !p.deleted).length, last: last);
});
