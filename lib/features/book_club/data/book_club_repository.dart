import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_book_club.dart';
import 'book_club_models.dart';

abstract interface class BookClubRepository {
  Future<ClubMonth> getCurrentMonth();

  /// Pinned first (open discussion on top), then most recent activity.
  Future<List<ClubThread>> getThreads();
  Future<ClubThread?> getThread(String id);
  Future<List<ThreadPost>> getPosts(String threadId);
  Future<BookPoll?> getActivePoll();
  Future<Book?> getBook(String id);
}

class MockBookClubRepository implements BookClubRepository {
  const MockBookClubRepository();

  @override
  Future<ClubMonth> getCurrentMonth() async {
    final now = DateTime.now();
    return ClubMonth(month: DateTime(now.year, now.month), book: mockCurrentBook);
  }

  @override
  Future<List<ClubThread>> getThreads() async => [...mockThreads]..sort((a, b) {
        int rank(ClubThread t) => t.isOpenDiscussion ? 0 : (t.isPinned ? 1 : 2);
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : b.lastActivity.compareTo(a.lastActivity);
      });

  @override
  Future<ClubThread?> getThread(String id) async =>
      mockThreads.where((t) => t.id == id).firstOrNull;

  @override
  Future<List<ThreadPost>> getPosts(String threadId) async =>
      [for (final p in mockThreadPosts) if (p.threadId == threadId) p]
        ..sort((a, b) => a.postedAt.compareTo(b.postedAt));

  @override
  Future<BookPoll?> getActivePoll() async => mockActivePoll();

  @override
  Future<Book?> getBook(String id) async => mockBooks.where((b) => b.id == id).firstOrNull;
}

final bookClubRepositoryProvider = Provider<BookClubRepository>(
  (ref) => const MockBookClubRepository(),
);

final clubMonthProvider = FutureProvider<ClubMonth>(
  (ref) => ref.watch(bookClubRepositoryProvider).getCurrentMonth(),
);

final threadsProvider = FutureProvider<List<ClubThread>>(
  (ref) => ref.watch(bookClubRepositoryProvider).getThreads(),
);

final threadProvider = FutureProvider.family<ClubThread?, String>(
  (ref, id) => ref.watch(bookClubRepositoryProvider).getThread(id),
);

final threadPostsProvider = FutureProvider.family<List<ThreadPost>, String>(
  (ref, id) => ref.watch(bookClubRepositoryProvider).getPosts(id),
);

final activePollProvider = FutureProvider<BookPoll?>(
  (ref) => ref.watch(bookClubRepositoryProvider).getActivePoll(),
);

final bookProvider = FutureProvider.family<Book?, String>(
  (ref, id) => ref.watch(bookClubRepositoryProvider).getBook(id),
);
