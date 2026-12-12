import '../../audio/data/audio_post.dart';
import '../../book_club/data/book_club_models.dart';
import 'roles.dart';

enum ReportStatus { open, actioned, dismissed }

enum RecStatus {
  fresh('New'),
  shortlisted('Shortlisted'),
  used('Used');

  const RecStatus(this.label);
  final String label;
}

/// One line of `moderation_log`: who did what, to what, when.
class ModLogEntry {
  const ModLogEntry({
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.at,
    this.note = '',
  });

  factory ModLogEntry.fromJson(Map<String, Object?> j) => ModLogEntry(
        actorId: j['actorId']! as String,
        actorName: j['actorName']! as String,
        action: j['action']! as String,
        targetType: j['targetType']! as String,
        targetId: j['targetId']! as String,
        at: DateTime.parse(j['at']! as String),
        note: (j['note'] as String?) ?? '',
      );

  final String actorId;
  final String actorName;

  /// "remove post", "suspend member", "publish audio"…
  final String action;

  /// post | profile | audio | thread | book | poll | report | recommendation
  final String targetType;
  final String targetId;
  final DateTime at;
  final String note;

  Map<String, Object?> toJson() => {
        'actorId': actorId,
        'actorName': actorName,
        'action': action,
        'targetType': targetType,
        'targetId': targetId,
        'at': at.toIso8601String(),
        'note': note,
      };
}

/// What the backend will hold for admins (audio_posts, threads,
/// club_months, polls, reports status, profiles.role / is_suspended,
/// moderation_log). Kept on the phone for now, as one JSON value.
class AdminState {
  const AdminState({
    required this.audio,
    this.threads = const [],
    this.pinned = const {},
    this.locked = const {},
    this.deletedThreads = const {},
    this.month,
    this.nextBook,
    this.poll,
    this.pollSet = false,
    this.recStatus = const {},
    this.reportStatus = const {},
    this.removedPosts = const {},
    this.suspended = const {},
    this.roles = const {},
    this.log = const [],
  });

  factory AdminState.fromJson(Map<String, Object?> j) {
    Map<String, T> map<T>(String k, T Function(Object?) f) =>
        {for (final e in ((j[k] as Map?) ?? const {}).entries) e.key as String: f(e.value)};
    final m = j['month'] as Map?;
    return AdminState(
      audio: [for (final a in j['audio']! as List) AudioPost.fromJson((a as Map).cast())],
      threads: [for (final t in (j['threads'] as List?) ?? const []) ClubThread.fromJson((t as Map).cast())],
      pinned: map('pinned', (v) => v! as bool),
      locked: map('locked', (v) => v! as bool),
      deletedThreads: {...((j['deletedThreads'] as List?) ?? const []).cast<String>()},
      month: m == null
          ? null
          : ClubMonth(
              month: DateTime.parse(m['month']! as String),
              book: Book.fromJson((m['book']! as Map).cast()),
              weeks: (m['weeks']! as List).cast<String>(),
            ),
      nextBook: j['nextBook'] == null ? null : Book.fromJson((j['nextBook']! as Map).cast()),
      poll: j['poll'] == null ? null : BookPoll.fromJson((j['poll']! as Map).cast()),
      pollSet: (j['pollSet'] as bool?) ?? false,
      recStatus: map('recStatus', (v) => RecStatus.values.byName(v! as String)),
      reportStatus: map('reportStatus', (v) => ReportStatus.values.byName(v! as String)),
      removedPosts: {...((j['removedPosts'] as List?) ?? const []).cast<String>()},
      suspended: map('suspended', (v) => v == null ? null : DateTime.parse(v as String)),
      roles: map('roles', (v) => UserRole.byName(v as String?)),
      log: [for (final e in (j['log'] as List?) ?? const []) ModLogEntry.fromJson((e as Map).cast())],
    );
  }

  /// All of Stan's audio, drafts included.
  final List<AudioPost> audio;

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
  final Map<String, ReportStatus> reportStatus;

  /// Posts removed by a moderator.
  final Set<String> removedPosts;

  /// Suspended members: until when (null = permanent).
  final Map<String, DateTime?> suspended;

  /// Role changes for members (not the signed-in user, whose role is on
  /// their profile).
  final Map<String, UserRole> roles;

  /// Newest first.
  final List<ModLogEntry> log;

  bool isSuspended(String memberId, DateTime now) {
    if (!suspended.containsKey(memberId)) return false;
    final until = suspended[memberId];
    return until == null || now.isBefore(until);
  }

  List<AudioPost> get published =>
      [for (final a in audio) if (!a.isDraft) a]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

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

  AdminState copyWith({
    List<AudioPost>? audio,
    List<ClubThread>? threads,
    Map<String, bool>? pinned,
    Map<String, bool>? locked,
    Set<String>? deletedThreads,
    ClubMonth? month,
    Book? nextBook,
    BookPoll? poll,
    bool? pollSet,
    Map<String, RecStatus>? recStatus,
    Map<String, ReportStatus>? reportStatus,
    Set<String>? removedPosts,
    Map<String, DateTime?>? suspended,
    Map<String, UserRole>? roles,
    List<ModLogEntry>? log,
  }) =>
      AdminState(
        audio: audio ?? this.audio,
        threads: threads ?? this.threads,
        pinned: pinned ?? this.pinned,
        locked: locked ?? this.locked,
        deletedThreads: deletedThreads ?? this.deletedThreads,
        month: month ?? this.month,
        nextBook: nextBook ?? this.nextBook,
        poll: poll ?? this.poll,
        pollSet: pollSet ?? this.pollSet,
        recStatus: recStatus ?? this.recStatus,
        reportStatus: reportStatus ?? this.reportStatus,
        removedPosts: removedPosts ?? this.removedPosts,
        suspended: suspended ?? this.suspended,
        roles: roles ?? this.roles,
        log: log ?? this.log,
      );

  Map<String, Object?> toJson() => {
        'audio': [for (final a in audio) a.toJson()],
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
        'reportStatus': {for (final e in reportStatus.entries) e.key: e.value.name},
        'removedPosts': [...removedPosts],
        'suspended': {for (final e in suspended.entries) e.key: e.value?.toIso8601String()},
        'roles': {for (final e in roles.entries) e.key: e.value.name},
        'log': [for (final e in log) e.toJson()],
      };
}
