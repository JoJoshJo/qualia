import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/storage/safe_json.dart';
import '../../admin/data/admin_state.dart' show RecStatus;
import 'book_club_models.dart';

/// What admins have changed in the book club: their threads, pin / lock /
/// delete changes, this month's book, the vote and recommendation status.
class ClubAdmin {
  const ClubAdmin({
    this.threads = const [],
    this.pinned = const {},
    this.locked = const {},
    this.deletedThreads = const {},
    this.month,
    this.nextBook,
    this.poll,
    this.pollSet = false,
    this.recStatus = const {},
  });

  /// Reads what it can: bad entries are dropped, a bad field is left out.
  factory ClubAdmin.fromJson(Map<String, Object?> j) {
    T? field<T>(T Function() read) {
      try {
        return read();
      } catch (_) {
        return null;
      }
    }

    Map<String, T> map<T>(String k, T Function(Object?) f) {
      final m = j[k];
      if (m is! Map) return const {};
      return {
        for (final e in m.entries)
          if (field(() => f(e.value)) case final T v) e.key as String: v,
      };
    }

    return ClubAdmin(
      threads: [
        for (final t in (j['threads'] as List?) ?? const [])
          if (SafeJson.one(t, ClubThread.fromJson) case final ClubThread v) v,
      ],
      pinned: map('pinned', (v) => v! as bool),
      locked: map('locked', (v) => v! as bool),
      deletedThreads: field(() => {...(j['deletedThreads']! as List).cast<String>()}) ?? const {},
      month: field(() {
        final m = j['month']! as Map;
        return ClubMonth(
          month: DateTime.parse(m['month']! as String),
          book: Book.fromJson((m['book']! as Map).cast()),
          weeks: (m['weeks']! as List).cast<String>(),
        );
      }),
      nextBook: SafeJson.one(j['nextBook'], Book.fromJson),
      poll: SafeJson.one(j['poll'], BookPoll.fromJson),
      pollSet: j['pollSet'] == true,
      recStatus: map('recStatus', (v) => RecStatus.values.byName(v! as String)),
    );
  }

  /// Threads created in the admin.
  final List<ClubThread> threads;

  /// Pin / lock changes to any thread, by id.
  final Map<String, bool> pinned;
  final Map<String, bool> locked;
  final Set<String> deletedThreads;

  /// This month's book when set in the admin.
  final ClubMonth? month;

  /// The vote's winner, picked as next month's book.
  final Book? nextBook;

  /// The vote, once an admin has opened or closed one ([pollSet]).
  final BookPoll? poll;
  final bool pollSet;

  final Map<String, RecStatus> recStatus;

  /// [base] threads with admin threads added, deletions and pin/lock
  /// changes applied, sorted: open discussion, pinned, newest.
  List<ClubThread> applyThreads(List<ClubThread> base) {
    final all = [
      for (final t in [...base, ...threads])
        if (!deletedThreads.contains(t.id)) t.copyWith(isPinned: pinned[t.id], isLocked: locked[t.id]),
    ];
    int rank(ClubThread t) => t.isOpenDiscussion ? 0 : (t.isPinned ? 1 : 2);
    return all
      ..sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : b.createdAt.compareTo(a.createdAt);
      });
  }

  ClubAdmin copyWith({
    List<ClubThread>? threads,
    Map<String, bool>? pinned,
    Map<String, bool>? locked,
    Set<String>? deletedThreads,
    ClubMonth? month,
    Book? nextBook,
    BookPoll? poll,
    bool? pollSet,
    Map<String, RecStatus>? recStatus,
  }) =>
      ClubAdmin(
        threads: threads ?? this.threads,
        pinned: pinned ?? this.pinned,
        locked: locked ?? this.locked,
        deletedThreads: deletedThreads ?? this.deletedThreads,
        month: month ?? this.month,
        nextBook: nextBook ?? this.nextBook,
        poll: poll ?? this.poll,
        pollSet: pollSet ?? this.pollSet,
        recStatus: recStatus ?? this.recStatus,
      );

  Map<String, Object?> toJson() => {
        'threads': [for (final t in threads) t.toJson()],
        'pinned': pinned,
        'locked': locked,
        'deletedThreads': [...deletedThreads],
        'month': month == null
            ? null
            : {
                'month': month!.month.toIso8601String(),
                'book': month!.book.toJson(),
                'weeks': month!.weeks,
              },
        'nextBook': nextBook?.toJson(),
        'poll': poll?.toJson(),
        'pollSet': pollSet,
        'recStatus': {for (final e in recStatus.entries) e.key: e.value.name},
      };
}

/// Book club admin data (threads, club_months, polls, recommendation
/// status). Role checks happen in the admin controller.
abstract interface class ClubAdminRepository {
  Future<ClubAdmin> get();
  Future<void> addThreads(List<ClubThread> threads);
  Future<void> setPinned(String threadId, bool pinned);
  Future<void> setLocked(String threadId, bool locked);
  Future<void> deleteThread(String threadId);
  Future<void> setMonth(ClubMonth month);

  /// Replaces the vote (opened or closed in the admin).
  Future<void> setPoll(BookPoll poll);
  Future<void> setNextBook(Book book);
  Future<void> setRecStatus(Map<String, RecStatus> changes);
}

/// Mock: kept on the phone. Stands in for the server, so it is kept when
/// someone signs out.
class MockClubAdminRepository implements ClubAdminRepository {
  MockClubAdminRepository(this._prefs);

  static const key = 'server.club_admin';

  final SharedPreferences _prefs;

  ClubAdmin _load() {
    final j = SafeJson.map(SafeJson.string(_prefs, key));
    return j == null ? const ClubAdmin() : ClubAdmin.fromJson(j);
  }

  Future<void> _update(ClubAdmin Function(ClubAdmin) f) =>
      _prefs.setString(key, jsonEncode(f(_load()).toJson()));

  @override
  Future<ClubAdmin> get() async => _load();

  @override
  Future<void> addThreads(List<ClubThread> threads) => _update((s) => s.copyWith(threads: [...s.threads, ...threads]));

  @override
  Future<void> setPinned(String threadId, bool pinned) =>
      _update((s) => s.copyWith(pinned: {...s.pinned, threadId: pinned}));

  @override
  Future<void> setLocked(String threadId, bool locked) =>
      _update((s) => s.copyWith(locked: {...s.locked, threadId: locked}));

  @override
  Future<void> deleteThread(String threadId) =>
      _update((s) => s.copyWith(deletedThreads: {...s.deletedThreads, threadId}));

  @override
  Future<void> setMonth(ClubMonth month) => _update((s) => s.copyWith(month: month));

  @override
  Future<void> setPoll(BookPoll poll) => _update((s) => s.copyWith(poll: poll, pollSet: true));

  @override
  Future<void> setNextBook(Book book) => _update((s) => s.copyWith(nextBook: book));

  @override
  Future<void> setRecStatus(Map<String, RecStatus> changes) =>
      _update((s) => s.copyWith(recStatus: {...s.recStatus, ...changes}));
}

/// Invalidated after every admin write, so everything below reloads.
final clubAdminRepositoryProvider = Provider<ClubAdminRepository>(
  (ref) => MockClubAdminRepository(ref.watch(sharedPreferencesProvider)),
);

final clubAdminProvider = FutureProvider<ClubAdmin>((ref) => ref.watch(clubAdminRepositoryProvider).get());
