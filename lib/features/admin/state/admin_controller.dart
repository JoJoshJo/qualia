import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/prefs.dart';
import '../../../mock/mock_audio.dart';
import '../../../mock/mock_book_club.dart';
import '../../audio/data/audio_post.dart';
import '../../auth/data/session.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/data/club_rules.dart';
import '../../book_club/state/club_local.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/admin_state.dart';
import '../data/roles.dart';

/// The signed-in user's role (mock: on their profile).
final currentRoleProvider = Provider<UserRole>(
  (ref) => ref.watch(sessionProvider.select((s) => s.profile?.role ?? UserRole.user)),
);

/// Admin and moderation actions. Every action checks the caller's role
/// here, not only in the UI: called directly by a member it throws
/// [AdminDenied] and changes nothing. Each action is written to the
/// moderation log.
class AdminController extends Notifier<AdminState> {
  /// Kept when someone signs out: it stands in for the server.
  static const key = 'admin.server';

  @override
  AdminState build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return AdminState(audio: [...mockAudioPosts]);
    return AdminState.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
  }

  DateTime get _now => ref.read(clockProvider)();
  UserRole get _role => ref.read(currentRoleProvider);
  ClubMember get _me => ref.read(clubMeProvider);

  void _need(UserRole role) {
    if (!_role.atLeast(role)) throw AdminDenied(role);
  }

  Future<void> _set(AdminState s, {String? action, String? type, String? id, String note = ''}) async {
    state = action == null
        ? s
        : s.copyWith(log: [
            ModLogEntry(
              actorId: _me.id,
              actorName: _me.name,
              action: action,
              targetType: type!,
              targetId: id!,
              at: _now,
              note: note,
            ),
            ...s.log,
          ]);
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode(state.toJson()));
  }

  String _id(String prefix) => '$prefix-${_now.microsecondsSinceEpoch}-${state.log.length}';

  // ── Audio (admins) ───────────────────────────────────────────────────

  /// Creates or updates [post]. [publish] makes it live in Stan's audio and
  /// Home right away; otherwise it's saved as a draft. Returns the saved post.
  Future<AudioPost> saveAudio(AudioPost post, {required bool publish}) async {
    _need(UserRole.admin);
    if (post.title.trim().isEmpty) throw ArgumentError('Add a title.');
    if (post.audioAsset.isEmpty || post.durationSec <= 0) throw ArgumentError('Pick an audio file.');
    final old = state.audio.where((a) => a.id == post.id).firstOrNull;
    final goingLive = publish && (old == null || old.isDraft);
    final saved = post.copyWith(
      title: post.title.trim(),
      description: post.description.trim(),
      isDraft: !publish,
      publishedAt: goingLive || !publish ? _now : old?.publishedAt,
    );
    await _set(
      state.copyWith(audio: [for (final a in state.audio) if (a.id != post.id) a, saved]),
      action: publish ? (goingLive ? 'publish audio' : 'edit audio') : 'save audio draft',
      type: 'audio',
      id: saved.id,
      note: saved.title,
    );
    return saved;
  }

  String newAudioId() => _id('audio');

  Future<void> unpublishAudio(String id) async {
    _need(UserRole.admin);
    await _set(
      state.copyWith(audio: [for (final a in state.audio) a.id == id ? a.copyWith(isDraft: true) : a]),
      action: 'unpublish audio',
      type: 'audio',
      id: id,
    );
  }

  Future<void> deleteAudio(String id) async {
    _need(UserRole.admin);
    await _set(
      state.copyWith(audio: [for (final a in state.audio) if (a.id != id) a]),
      action: 'delete audio',
      type: 'audio',
      id: id,
    );
  }

  // ── Threads (admins) ─────────────────────────────────────────────────

  Future<ClubThread> createThread({required String title, required String body, bool pinned = false}) async {
    _need(UserRole.admin);
    if (title.trim().isEmpty || body.trim().isEmpty) throw ArgumentError('Add a title and a first post.');
    final t = ClubThread(
      id: _id('th'),
      title: title.trim(),
      body: body.trim(),
      author: ClubMember(id: _me.id, name: _me.name, isAdmin: true),
      createdAt: _now,
      isPinned: pinned,
    );
    await _set(state.copyWith(threads: [...state.threads, t]),
        action: 'create thread', type: 'thread', id: t.id, note: t.title);
    return t;
  }

  Future<void> setPinned(String threadId, bool pinned) async {
    _need(UserRole.admin);
    await _set(state.copyWith(pinned: {...state.pinned, threadId: pinned}),
        action: pinned ? 'pin thread' : 'unpin thread', type: 'thread', id: threadId);
  }

  Future<void> setLocked(String threadId, bool locked) async {
    _need(UserRole.admin);
    await _set(state.copyWith(locked: {...state.locked, threadId: locked}),
        action: locked ? 'lock thread' : 'unlock thread', type: 'thread', id: threadId);
  }

  /// Open discussion can't be deleted.
  Future<void> deleteThread(String threadId) async {
    _need(UserRole.admin);
    if (threadId == 't-open') throw ArgumentError('Open discussion stays.');
    await _set(state.copyWith(deletedThreads: {...state.deletedThreads, threadId}),
        action: 'delete thread', type: 'thread', id: threadId);
  }

  // ── This month's book (admins) ───────────────────────────────────────

  /// Sets this month's book and reading schedule ([weeks]: chapters per
  /// week, e.g. "1–5"; blank = no chapters). With [weekThreads], adds a
  /// "Week n" thread for each week.
  Future<void> setMonth(Book book, List<String> weeks, {bool weekThreads = false}) async {
    _need(UserRole.admin);
    if (book.title.trim().isEmpty || book.author.trim().isEmpty) throw ArgumentError('Add a title and author.');
    if (weeks.isEmpty || weeks.length > 6) throw ArgumentError('1 to 6 weeks.');
    final now = _now;
    final month = ClubMonth(month: DateTime(now.year, now.month), book: book, weeks: weeks);
    final created = [
      if (weekThreads)
        for (final (i, chapters) in weeks.indexed)
          ClubThread(
            id: '${_id('th')}-w${i + 1}',
            title: chapters.trim().isEmpty ? 'Week ${i + 1}' : 'Week ${i + 1}: chapters ${chapters.trim()}',
            body: chapters.trim().isEmpty
                ? 'This week in ${book.title}. What stayed with you?'
                : 'This week we read chapters ${chapters.trim()} of ${book.title}. What stayed with you?',
            author: ClubMember(id: _me.id, name: _me.name, isAdmin: true),
            // Week 1 listed first.
            createdAt: now.subtract(Duration(seconds: i)),
            bookId: book.id,
          ),
    ];
    await _set(state.copyWith(month: month, threads: [...state.threads, ...created]),
        action: 'set book', type: 'book', id: book.id, note: '${book.title} · ${weeks.length} weeks');
  }

  // ── Votes (admins) ───────────────────────────────────────────────────

  /// Opens a vote between 3 and 4 books, closing at [closesAt].
  Future<BookPoll> openVote(List<Book> books, DateTime closesAt, {String title = 'Pick next month\'s book'}) async {
    _need(UserRole.admin);
    if (books.length < 3 || books.length > 4) throw ArgumentError('Pick 3 or 4 books.');
    if (!closesAt.isAfter(_now)) throw ArgumentError('The closing date must be in the future.');
    final poll = BookPoll(
      id: _id('poll'),
      title: title,
      options: books,
      votes: {for (final b in books) b.id: 0},
      closesAt: closesAt,
    );
    final recs = {...state.recStatus};
    for (final b in books) {
      if (b.id.startsWith('rec:')) recs[b.id.substring(4)] = RecStatus.shortlisted;
    }
    await _set(state.copyWith(poll: poll, pollSet: true, recStatus: recs),
        action: 'open vote', type: 'poll', id: poll.id, note: books.map((b) => b.title).join(', '));
    return poll;
  }

  Future<BookPoll?> _currentPoll() async =>
      state.pollSet ? state.poll : await ref.read(bookClubRepositoryProvider).getActivePoll();

  /// Closes the vote now.
  Future<void> closeVote() async {
    _need(UserRole.admin);
    final poll = await _currentPoll();
    if (poll == null || !ClubRules.isOpen(poll, _now)) throw StateError('No open vote.');
    final closed = poll.closedAt(_now);
    await _set(state.copyWith(poll: closed, pollSet: true), action: 'close vote', type: 'poll', id: poll.id);
  }

  /// After the vote closes: the winner becomes next month's book.
  Future<Book> pickWinner() async {
    _need(UserRole.admin);
    final poll = await _currentPoll();
    if (poll == null) throw StateError('No vote.');
    if (ClubRules.isOpen(poll, _now)) throw StateError('Close the vote first.');
    final winner = ClubRules.winner(poll, ref.read(clubLocalProvider).votes[poll.id]);
    final recs = {...state.recStatus};
    if (winner.id.startsWith('rec:')) recs[winner.id.substring(4)] = RecStatus.used;
    await _set(state.copyWith(nextBook: winner, recStatus: recs),
        action: 'pick winner', type: 'book', id: winner.id, note: winner.title);
    return winner;
  }

  // ── Recommendations (admins) ─────────────────────────────────────────

  Future<void> setRecStatus(String recId, RecStatus status) async {
    _need(UserRole.admin);
    await _set(state.copyWith(recStatus: {...state.recStatus, recId: status}),
        action: 'mark ${status.label.toLowerCase()}', type: 'recommendation', id: recId);
  }

  // ── Moderation (moderators and admins) ───────────────────────────────

  /// Removes a post for everyone. With [reportId], the report is closed.
  Future<void> removePost(String postId, {String? reportId}) async {
    _need(UserRole.moderator);
    await _set(
      state.copyWith(
        removedPosts: {...state.removedPosts, postId},
        reportStatus: reportId == null ? null : {...state.reportStatus, reportId: ReportStatus.actioned},
      ),
      action: 'remove post',
      type: 'post',
      id: postId,
      note: reportId == null ? '' : 'report $reportId',
    );
  }

  Future<void> dismissReport(String reportId) async {
    _need(UserRole.moderator);
    await _set(state.copyWith(reportStatus: {...state.reportStatus, reportId: ReportStatus.dismissed}),
        action: 'dismiss report', type: 'report', id: reportId);
  }

  /// The role a member has (the signed-in user's is on their profile).
  UserRole roleOf(String memberId) {
    if (memberId == _me.id) return _role;
    return state.roles[memberId] ??
        (mockMembers.where((m) => m.id == memberId).firstOrNull?.isAdmin == true ? UserRole.admin : UserRole.user);
  }

  /// Suspends [memberId] for [days], or permanently when null. They can
  /// read but not post. Moderators can't suspend admins; nobody suspends
  /// themself.
  Future<void> suspend(String memberId, {int? days, String? reportId}) async {
    _need(UserRole.moderator);
    if (memberId == _me.id) throw ArgumentError('You can\'t suspend yourself.');
    if (roleOf(memberId) == UserRole.admin && _role != UserRole.admin) throw const AdminDenied(UserRole.admin);
    final until = days == null ? null : _now.add(Duration(days: days));
    await _set(
      state.copyWith(
        suspended: {...state.suspended, memberId: until},
        reportStatus: reportId == null ? null : {...state.reportStatus, reportId: ReportStatus.actioned},
      ),
      action: 'suspend member',
      type: 'profile',
      id: memberId,
      note: days == null ? 'permanent' : '$days days',
    );
  }

  Future<void> unsuspend(String memberId) async {
    _need(UserRole.moderator);
    await _set(state.copyWith(suspended: {...state.suspended}..remove(memberId)),
        action: 'unsuspend member', type: 'profile', id: memberId);
  }

  /// Admins only; not your own role (that's set on your profile).
  Future<void> setRole(String memberId, UserRole role) async {
    _need(UserRole.admin);
    if (memberId == _me.id) throw ArgumentError('You can\'t change your own role.');
    await _set(state.copyWith(roles: {...state.roles, memberId: role}),
        action: 'set role', type: 'profile', id: memberId, note: role.name);
  }
}

final adminProvider = NotifierProvider<AdminController, AdminState>(AdminController.new);
