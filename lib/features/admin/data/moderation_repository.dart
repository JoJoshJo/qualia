import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/storage/safe_json.dart';
import '../../../mock/mock_book_club.dart';
import '../../book_club/data/book_club_models.dart';
import 'admin_state.dart';
import 'roles.dart';

/// Moderation data: report status, removed posts, suspensions, member
/// roles and the moderation log.
class Moderation {
  const Moderation({
    this.reportStatus = const {},
    this.removedPosts = const {},
    this.suspended = const {},
    this.roles = const {},
    this.log = const [],
  });

  /// Reads what it can: bad entries are dropped.
  factory Moderation.fromJson(Map<String, Object?> j) {
    Map<String, T> map<T>(String k, T Function(Object?) f) {
      final m = j[k];
      if (m is! Map) return const {};
      final out = <String, T>{};
      for (final e in m.entries) {
        try {
          out[e.key as String] = f(e.value);
        } catch (_) {}
      }
      return out;
    }

    final removed = j['removedPosts'];
    return Moderation(
      reportStatus: map('reportStatus', (v) => ReportStatus.values.byName(v! as String)),
      removedPosts: {if (removed is List) ...removed.whereType<String>()},
      suspended: map('suspended', (v) => v == null ? null : DateTime.parse(v as String)),
      roles: map('roles', (v) => UserRole.byName(v as String?)),
      log: [
        for (final e in (j['log'] is List ? j['log']! as List : const []))
          if (SafeJson.one(e, ModLogEntry.fromJson) case final ModLogEntry v) v,
      ],
    );
  }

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

  /// [m]'s role: changed in the admin, else admin for club admins.
  UserRole roleOf(ClubMember m) => roles[m.id] ?? (m.isAdmin ? UserRole.admin : UserRole.user);

  Moderation copyWith({
    Map<String, ReportStatus>? reportStatus,
    Set<String>? removedPosts,
    Map<String, DateTime?>? suspended,
    Map<String, UserRole>? roles,
    List<ModLogEntry>? log,
  }) =>
      Moderation(
        reportStatus: reportStatus ?? this.reportStatus,
        removedPosts: removedPosts ?? this.removedPosts,
        suspended: suspended ?? this.suspended,
        roles: roles ?? this.roles,
        log: log ?? this.log,
      );

  Map<String, Object?> toJson() => {
        'reportStatus': {for (final e in reportStatus.entries) e.key: e.value.name},
        'removedPosts': [...removedPosts],
        'suspended': {for (final e in suspended.entries) e.key: e.value?.toIso8601String()},
        'roles': {for (final e in roles.entries) e.key: e.value.name},
        'log': [for (final e in log) e.toJson()],
      };
}

/// Moderation (reports, profiles.role / is_suspended, moderation_log) and
/// what moderators review: everyone's reports, members and book
/// recommendations. Role checks happen in the admin controller.
abstract interface class ModerationRepository {
  Future<Moderation> get();
  Future<void> setReportStatus(String reportId, ReportStatus status);
  Future<void> removePost(String postId);

  /// Until [until], or permanently when null.
  Future<void> suspend(String memberId, DateTime? until);
  Future<void> unsuspend(String memberId);
  Future<void> setRole(String memberId, UserRole role);

  /// Adds [entry] to the top of the log.
  Future<void> log(ModLogEntry entry);

  /// Other members' reports (the user's own come from the club's local
  /// store until there's a server).
  Future<List<QueuedReport>> getReports(DateTime now);

  /// Club members other than the signed-in user.
  Future<List<ClubMember>> getMembers();

  /// Other members' book recommendations, with their ids.
  Future<List<(String id, ClubMember from, BookRecommendation rec)>> getRecommendations();
}

/// Mock: kept on the phone, with sample members, reports and
/// recommendations. Stands in for the server, so it is kept when someone
/// signs out.
class MockModerationRepository implements ModerationRepository {
  MockModerationRepository(this._prefs);

  static const key = 'server.moderation';

  final SharedPreferences _prefs;

  Moderation _load() {
    final j = SafeJson.map(SafeJson.string(_prefs, key));
    return j == null ? const Moderation() : Moderation.fromJson(j);
  }

  Future<void> _update(Moderation Function(Moderation) f) =>
      _prefs.setString(key, jsonEncode(f(_load()).toJson()));

  @override
  Future<Moderation> get() async => _load();

  @override
  Future<void> setReportStatus(String reportId, ReportStatus status) =>
      _update((s) => s.copyWith(reportStatus: {...s.reportStatus, reportId: status}));

  @override
  Future<void> removePost(String postId) => _update((s) => s.copyWith(removedPosts: {...s.removedPosts, postId}));

  @override
  Future<void> suspend(String memberId, DateTime? until) =>
      _update((s) => s.copyWith(suspended: {...s.suspended, memberId: until}));

  @override
  Future<void> unsuspend(String memberId) => _update((s) => s.copyWith(suspended: {...s.suspended}..remove(memberId)));

  @override
  Future<void> setRole(String memberId, UserRole role) =>
      _update((s) => s.copyWith(roles: {...s.roles, memberId: role}));

  @override
  Future<void> log(ModLogEntry entry) => _update((s) => s.copyWith(log: [entry, ...s.log]));

  @override
  Future<List<QueuedReport>> getReports(DateTime now) async => mockReports(now);

  @override
  Future<List<ClubMember>> getMembers() async => mockMembers;

  @override
  Future<List<(String, ClubMember, BookRecommendation)>> getRecommendations() async => mockRecommendations;
}

/// Invalidated after every moderation write, so everything below reloads.
final moderationRepositoryProvider = Provider<ModerationRepository>(
  (ref) => MockModerationRepository(ref.watch(sharedPreferencesProvider)),
);

final moderationProvider = FutureProvider<Moderation>((ref) => ref.watch(moderationRepositoryProvider).get());
