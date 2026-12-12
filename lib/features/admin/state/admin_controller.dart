import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audio/data/audio_post.dart';
import '../../audio/data/audio_repository.dart';
import '../../auth/data/session.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/data/club_admin_repository.dart';
import '../../book_club/data/club_rules.dart';
import '../../book_club/state/club_local.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/admin_state.dart';
import '../data/moderation_repository.dart';
import '../data/roles.dart';

/// The signed-in user's role (mock: on their profile).
final currentRoleProvider = Provider<UserRole>(
  (ref) => ref.watch(sessionProvider.select((s) => s.profile?.role ?? UserRole.user)),
);

/// Admin and moderation actions. Every action checks the caller's role
/// here, not only in the UI: called directly by a member it throws
/// [AdminDenied] and changes nothing. Each action is written to the
/// moderation log. Data lives in the audio, book club admin and
/// moderation repositories; each action writes through them and returns
/// once the screens' providers have reloaded.
class AdminController extends Notifier<void> {
  @override
  void build() {}

  int _seq = 0;

  DateTime get _now => ref.read(clockProvider)();
  UserRole get _role => ref.read(currentRoleProvider);
  ClubMember get _me => ref.read(clubMeProvider);
  AudioRepository get _audio => ref.read(audioRepositoryProvider);
  ClubAdminRepository get _club => ref.read(clubAdminRepositoryProvider);
  ModerationRepository get _mod => ref.read(moderationRepositoryProvider);

  void _need(UserRole role) {
    if (!_role.atLeast(role)) throw AdminDenied(role);
  }

  /// Logs the action, then reloads what changed.
  Future<void> _done(
    String action,
    String type,
    String id, {
    String note = '',
    bool audio = false,
    bool club = false,
  }) async {
    await _mod.log(
      ModLogEntry(
        actorId: _me.id,
        actorName: _me.name,
        action: action,
        targetType: type,
        targetId: id,
        at: _now,
        note: note,
      ),
    );
    if (audio) ref.invalidate(audioRepositoryProvider);
    if (club) ref.invalidate(clubAdminRepositoryProvider);
    ref.invalidate(moderationRepositoryProvider);
    await Future.wait([
      ref.read(moderationProvider.future),
      if (audio) ref.read(audioLibraryProvider.future),
      if (club) ref.read(clubAdminProvider.future),
    ]);
  }

  String _id(String prefix) => '$prefix-${_now.microsecondsSinceEpoch}-${_seq++}';

  // ── Audio (admins) ───────────────────────────────────────────────────

  /// Creates or updates [post]. [publish] makes it live in Stan's audio and
  /// Home right away; otherwise it's saved as a draft. Returns the saved post.
  Future<AudioPost> saveAudio(AudioPost post, {required bool publish}) async {
    _need(UserRole.admin);
    if (post.title.trim().isEmpty) throw ArgumentError('Add a title.');
    if (post.audioAsset.isEmpty || post.durationSec <= 0) throw ArgumentError('Pick an audio file.');
    final old = await _audio.getPost(post.id);
    final goingLive = publish && (old == null || old.isDraft);
    final saved = post.copyWith(
      title: post.title.trim(),
      description: post.description.trim(),
      isDraft: !publish,
      publishedAt: goingLive || !publish ? _now : old?.publishedAt,
    );
    await _audio.save(saved);
    await _done(
      publish ? (goingLive ? 'publish audio' : 'edit audio') : 'save audio draft',
      'audio',
      saved.id,
      note: saved.title,
      audio: true,
    );
    return saved;
  }

  String newAudioId() => _id('audio');

  Future<void> unpublishAudio(String id) async {
    _need(UserRole.admin);
    final post = await _audio.getPost(id);
    if (post == null) return;
    await _audio.save(post.copyWith(isDraft: true));
    await _done('unpublish audio', 'audio', id, audio: true);
  }

  Future<void> deleteAudio(String id) async {
    _need(UserRole.admin);
    await _audio.delete(id);
    await _done('delete audio', 'audio', id, audio: true);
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
    await _club.addThreads([t]);
    await _done('create thread', 'thread', t.id, note: t.title, club: true);
    return t;
  }

  Future<void> setPinned(String threadId, bool pinned) async {
    _need(UserRole.admin);
    await _club.setPinned(threadId, pinned);
    await _done(pinned ? 'pin thread' : 'unpin thread', 'thread', threadId, club: true);
  }

  Future<void> setLocked(String threadId, bool locked) async {
    _need(UserRole.admin);
    await _club.setLocked(threadId, locked);
    await _done(locked ? 'lock thread' : 'unlock thread', 'thread', threadId, club: true);
  }

  /// Open discussion can't be deleted.
  Future<void> deleteThread(String threadId) async {
    _need(UserRole.admin);
    if (threadId == 't-open') throw ArgumentError('Open discussion stays.');
    await _club.deleteThread(threadId);
    await _done('delete thread', 'thread', threadId, club: true);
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
    await _club.setMonth(month);
    if (created.isNotEmpty) await _club.addThreads(created);
    await _done('set book', 'book', book.id, note: '${book.title} · ${weeks.length} weeks', club: true);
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
    await _club.setPoll(poll);
    await _club.setRecStatus({
      for (final b in books)
        if (b.id.startsWith('rec:')) b.id.substring(4): RecStatus.shortlisted,
    });
    await _done('open vote', 'poll', poll.id, note: books.map((b) => b.title).join(', '), club: true);
    return poll;
  }

  Future<BookPoll?> _currentPoll() async {
    final club = await _club.get();
    return club.pollSet ? club.poll : await ref.read(bookClubRepositoryProvider).getActivePoll();
  }

  /// Closes the vote now.
  Future<void> closeVote() async {
    _need(UserRole.admin);
    final poll = await _currentPoll();
    if (poll == null || !ClubRules.isOpen(poll, _now)) throw StateError('No open vote.');
    final closed = poll.closedAt(_now);
    await _club.setPoll(closed);
    await _done('close vote', 'poll', poll.id, club: true);
  }

  /// After the vote closes: the winner becomes next month's book.
  Future<Book> pickWinner() async {
    _need(UserRole.admin);
    final poll = await _currentPoll();
    if (poll == null) throw StateError('No vote.');
    if (ClubRules.isOpen(poll, _now)) throw StateError('Close the vote first.');
    final winner = ClubRules.winner(poll, ref.read(clubLocalProvider).votes[poll.id]);
    await _club.setNextBook(winner);
    if (winner.id.startsWith('rec:')) await _club.setRecStatus({winner.id.substring(4): RecStatus.used});
    await _done('pick winner', 'book', winner.id, note: winner.title, club: true);
    return winner;
  }

  // ── Recommendations (admins) ─────────────────────────────────────────

  Future<void> setRecStatus(String recId, RecStatus status) async {
    _need(UserRole.admin);
    await _club.setRecStatus({recId: status});
    await _done('mark ${status.label.toLowerCase()}', 'recommendation', recId, club: true);
  }

  // ── Moderation (moderators and admins) ───────────────────────────────

  /// Removes a post for everyone. With [reportId], the report is closed.
  Future<void> removePost(String postId, {String? reportId}) async {
    _need(UserRole.moderator);
    await _mod.removePost(postId);
    if (reportId != null) await _mod.setReportStatus(reportId, ReportStatus.actioned);
    await _done('remove post', 'post', postId, note: reportId == null ? '' : 'report $reportId');
  }

  Future<void> dismissReport(String reportId) async {
    _need(UserRole.moderator);
    await _mod.setReportStatus(reportId, ReportStatus.dismissed);
    await _done('dismiss report', 'report', reportId);
  }

  /// The role a member has (the signed-in user's is on their profile).
  Future<UserRole> roleOf(String memberId) async {
    if (memberId == _me.id) return _role;
    final member = (await _mod.getMembers()).where((m) => m.id == memberId).firstOrNull;
    return (await _mod.get()).roleOf(member ?? ClubMember(id: memberId, name: 'Member'));
  }

  /// Suspends [memberId] for [days], or permanently when null. They can
  /// read but not post. Moderators can't suspend admins; nobody suspends
  /// themself.
  Future<void> suspend(String memberId, {int? days, String? reportId}) async {
    _need(UserRole.moderator);
    if (memberId == _me.id) throw ArgumentError('You can\'t suspend yourself.');
    if (await roleOf(memberId) == UserRole.admin && _role != UserRole.admin) throw const AdminDenied(UserRole.admin);
    final until = days == null ? null : _now.add(Duration(days: days));
    await _mod.suspend(memberId, until);
    if (reportId != null) await _mod.setReportStatus(reportId, ReportStatus.actioned);
    await _done('suspend member', 'profile', memberId, note: days == null ? 'permanent' : '$days days');
  }

  Future<void> unsuspend(String memberId) async {
    _need(UserRole.moderator);
    await _mod.unsuspend(memberId);
    await _done('unsuspend member', 'profile', memberId);
  }

  /// Admins only; not your own role (that's set on your profile).
  Future<void> setRole(String memberId, UserRole role) async {
    _need(UserRole.admin);
    if (memberId == _me.id) throw ArgumentError('You can\'t change your own role.');
    await _mod.setRole(memberId, role);
    await _done('set role', 'profile', memberId, note: role.name);
  }
}

final adminProvider = NotifierProvider<AdminController, void>(AdminController.new);
