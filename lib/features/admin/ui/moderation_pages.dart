import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../../mock/mock_book_club.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/state/club_local.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/admin_state.dart';
import '../data/roles.dart';
import '../state/admin_controller.dart';
import 'admin_common.dart';

/// Reports are reviewed within this (Apple 1.2; QUALIA_MASTER).
const reportTarget = Duration(hours: 24);

/// After this a report is shown in amber.
const reportAmberAfter = Duration(hours: 12);

const _amber = Color(0xFFE3A03C);

// ── Data for the screens ───────────────────────────────────────────────

class QueueItem {
  const QueueItem(this.report, this.status);

  final QueuedReport report;
  final ReportStatus status;
}

/// Everyone's reports (mock members + the user's own), newest first.
final reportQueueProvider = Provider<List<QueueItem>>((ref) {
  final now = ref.watch(clockProvider)();
  final status = ref.watch(adminProvider.select((a) => a.reportStatus));
  final me = ref.watch(clubMeProvider);
  final mine = ref.watch(clubLocalProvider.select((s) => s.reports));
  final all = [
    ...mockReports(now),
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

final openReportCountProvider =
    Provider<int>((ref) => ref.watch(reportQueueProvider).where((r) => r.status == ReportStatus.open).length);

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

/// The club's members (mock) plus the signed-in user.
final membersProvider = Provider<List<MemberInfo>>((ref) {
  final admin = ref.watch(adminProvider);
  final now = ref.watch(clockProvider)();
  final me = ref.watch(clubMeProvider);
  final myRole = ref.watch(currentRoleProvider);
  final ctrl = ref.read(adminProvider.notifier);
  return [
    for (final m in [...mockMembers, me])
      MemberInfo(
        m,
        m.id == me.id ? myRole : ctrl.roleOf(m.id),
        admin.isSuspended(m.id, now),
        admin.suspended[m.id],
      ),
  ];
});

ClubMember memberById(WidgetRef ref, String id) =>
    ref.read(membersProvider).where((m) => m.member.id == id).firstOrNull?.member ??
    ClubMember(id: id, name: 'Member');

// ── Suspend / role sheets (shared with posts and profiles) ─────────────

/// Suspend for 7 days or permanently. Returns whether it was done.
Future<bool> suspendMember(BuildContext context, WidgetRef ref, ClubMember m, {String? reportId}) async {
  final days = await showModalBottomSheet<int?>(
    context: context,
    backgroundColor: context.colors.surface,
    builder: (s) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
            child: Text('Suspend ${m.name}?', style: AppText.display(size: 22)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('They can still read, but can\'t post or reply.', style: AppText.sub(context, size: 14)),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('For 7 days'),
            onTap: () => Navigator.pop(s, 7),
          ),
          ListTile(
            leading: const Icon(Icons.block_rounded),
            title: const Text('Permanently'),
            onTap: () => Navigator.pop(s, -1),
          ),
        ],
      ),
    ),
  );
  if (days == null || !context.mounted) return false;
  return runAdmin(
    context,
    () => ref.read(adminProvider.notifier).suspend(m.id, days: days < 0 ? null : days, reportId: reportId),
    done: days < 0 ? '${m.name} is suspended.' : '${m.name} is suspended for 7 days.',
  );
}

/// Moderator view of a member: status, suspend / unsuspend, role (admins).
Future<void> showMemberAdmin(BuildContext context, WidgetRef ref, String memberId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      builder: (_) => _MemberAdminSheet(memberId: memberId),
    );

class _MemberAdminSheet extends ConsumerWidget {
  const _MemberAdminSheet({required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(membersProvider).where((m) => m.member.id == memberId).firstOrNull;
    if (info == null) return const SizedBox.shrink();
    final m = info.member;
    final isMe = m.id == ref.watch(clubMeProvider).id;
    final iAmAdmin = ref.watch(currentRoleProvider) == UserRole.admin;
    final ctrl = ref.read(adminProvider.notifier);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                QualiaAvatar(name: m.name, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isMe ? '${m.name} (you)' : m.name, style: AppText.display(size: 22)),
                      Text(
                        [
                          info.role.label,
                          if (info.suspended)
                            info.until == null ? 'Suspended' : 'Suspended until ${Format.shortDate(info.until!)}',
                        ].join(' · '),
                        style: AppText.sub(context, size: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!isMe)
              info.suspended
                  ? OutlinedButton.icon(
                      onPressed: () => runAdmin(context, () => ctrl.unsuspend(m.id), done: '${m.name} can post again.'),
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Unsuspend'),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => suspendMember(context, ref, m),
                      icon: const Icon(Icons.pause_circle_outline_rounded),
                      label: const Text('Suspend'),
                    ),
            if (iAmAdmin && !isMe) ...[
              const SizedBox(height: 16),
              Text('Role', style: AppText.body(weight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final r in UserRole.values)
                    QualiaPill(
                      label: r.label,
                      active: info.role == r,
                      onTap: info.role == r
                          ? null
                          : () async {
                              if (await confirm(context, 'Make ${m.name} ${r.label.toLowerCase()}?',
                                      _roleNote(r), 'Change role') &&
                                  context.mounted) {
                                await runAdmin(context, () => ctrl.setRole(m.id, r), done: '${m.name} is now ${r.label.toLowerCase()}.');
                              }
                            },
                    ),
                ],
              ),
            ],
            if (isMe)
              Text('Your own role is set on your profile.', style: AppText.sub(context, size: 13)),
          ],
        ),
      ),
    );
  }

  static String _roleNote(UserRole r) => switch (r) {
        UserRole.user => 'They lose access to the admin.',
        UserRole.moderator => 'They can handle reports, remove posts and suspend members.',
        UserRole.admin => 'They can do everything, including post audio and change roles.',
      };
}

// ── Reports queue ──────────────────────────────────────────────────────

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(reportQueueProvider);
    final shown = [for (final r in all) if ((r.status == ReportStatus.open) == _open) r];
    return AdminGate(
      min: UserRole.moderator,
      child: DetailScaffold(
        children: [
          const AdminTitle('Reports', subtitle: 'Newest first. We aim to act within 24 hours.'),
          Row(
            children: [
              QualiaPill(
                label: 'Open (${all.where((r) => r.status == ReportStatus.open).length})',
                active: _open,
                onTap: () => setState(() => _open = true),
              ),
              const SizedBox(width: 6),
              QualiaPill(label: 'Handled', active: !_open, onTap: () => setState(() => _open = false)),
            ],
          ),
          if (shown.isEmpty)
            Text(_open ? 'No open reports. All clear.' : 'Nothing handled yet.', style: AppText.sub(context, size: 14)),
          for (final r in shown) ReportCard(key: ValueKey(r.report.id), item: r),
        ],
      ),
    );
  }
}

class ReportCard extends ConsumerWidget {
  const ReportCard({super.key, required this.item});

  final QueueItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final r = item.report;
    final now = ref.watch(clockProvider)();
    final age = now.difference(r.createdAt);
    final overdue = age >= reportAmberAfter;
    final ctx = r.target == ReportTarget.post ? (ref.watch(allPostsProvider).value ?? const {})[r.targetId] : null;
    final removed = ref.watch(adminProvider.select((a) => a.removedPosts.contains(r.targetId)));
    final subject = r.target == ReportTarget.profile ? memberById(ref, r.targetId) : ctx?.post.author;
    final ctrl = ref.read(adminProvider.notifier);
    final open = item.status == ReportStatus.open;

    return GlassCard(
      borderColor: open && overdue ? _amber.withValues(alpha: 0.8) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${r.reason.label} · ${r.target == ReportTarget.post ? 'post' : 'profile'}',
                  style: AppText.body(weight: FontWeight.w500),
                ),
              ),
              if (open)
                Text(
                  '${age.inHours} h of ${reportTarget.inHours} h',
                  key: ValueKey('age-${r.id}'),
                  style: AppText.body(size: 12, color: overdue ? _amber : c.textSecondary, weight: overdue ? FontWeight.w600 : FontWeight.w400),
                )
              else
                Tag(item.status == ReportStatus.dismissed ? 'Dismissed' : 'Actioned'),
            ],
          ),
          const SizedBox(height: 2),
          Text('Reported by ${r.reporter.name}, ${Format.relative(r.createdAt, now: now)}',
              style: AppText.sub(context, size: 12)),
          if (r.details.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('"${r.details}"', style: AppText.body(size: 14).copyWith(fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 10),
          // The reported post in context.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: c.glassFill,
              border: Border.all(color: c.glassBorder),
            ),
            child: r.target == ReportTarget.profile
                ? Row(
                    children: [
                      QualiaAvatar(name: subject!.name, size: 30),
                      const SizedBox(width: 10),
                      Text(subject.name, style: AppText.body(weight: FontWeight.w500)),
                    ],
                  )
                : ctx == null
                    ? Text('This post is gone.', style: AppText.sub(context))
                    : GestureDetector(
                        onTap: () => context.push(Routes.thread(ctx.thread.id), extra: ctx.thread),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('In ${ctx.thread.title}', style: AppText.body(size: 12, color: c.accent)),
                            if (ctx.parent != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Replying to ${ctx.parent!.author.name}: ${ctx.parent!.body}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.sub(context, size: 12),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(ctx.post.author.name, style: AppText.body(size: 13, weight: FontWeight.w500)),
                            Text(ctx.post.body, style: AppText.body(size: 14).copyWith(height: 1.4)),
                            if (removed) ...[
                              const SizedBox(height: 4),
                              Text('Removed', style: AppText.body(size: 12, color: c.accent)),
                            ],
                          ],
                        ),
                      ),
          ),
          if (open) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                if (r.target == ReportTarget.post && ctx != null && !removed)
                  TextButton(
                    onPressed: () async {
                      if (await confirm(context, 'Remove this post?',
                              'It\'s hidden for everyone. Replies from others stay under a placeholder.', 'Remove') &&
                          context.mounted) {
                        await runAdmin(context, () => ctrl.removePost(r.targetId, reportId: r.id), done: 'Post removed.');
                      }
                    },
                    child: const Text('Remove post'),
                  ),
                TextButton(
                  onPressed: () => runAdmin(context, () => ctrl.dismissReport(r.id), done: 'Report dismissed.'),
                  child: const Text('Dismiss'),
                ),
                if (subject != null)
                  TextButton(
                    onPressed: () => suspendMember(context, ref, subject, reportId: r.id),
                    child: const Text('Suspend member'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ── Members ────────────────────────────────────────────────────────────

class MembersPage extends ConsumerStatefulWidget {
  const MembersPage({super.key});

  @override
  ConsumerState<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends ConsumerState<MembersPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final members = [
      for (final m in ref.watch(membersProvider))
        if (q.isEmpty || m.member.name.toLowerCase().contains(q)) m,
    ];
    return AdminGate(
      min: UserRole.moderator,
      child: DetailScaffold(
        children: [
          const AdminTitle('Members'),
          TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'Search members',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: context.colors.glassFill,
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          ),
          if (members.isEmpty) Text('No one matches "${_q.trim()}".', style: AppText.sub(context, size: 14)),
          for (final m in members)
            AdminRow(
              key: ValueKey(m.member.id),
              leading: QualiaAvatar(name: m.member.name, size: 36),
              title: m.member.name,
              tags: [
                if (m.role != UserRole.user) Tag(m.role.label, strong: true),
                if (m.suspended) Tag(m.until == null ? 'Suspended' : 'Suspended until ${Format.shortDate(m.until!)}'),
              ],
              onTap: () => showMemberAdmin(context, ref, m.member.id),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
        ],
      ),
    );
  }
}

// ── Log ────────────────────────────────────────────────────────────────

class ModLogPage extends ConsumerWidget {
  const ModLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(adminProvider.select((a) => a.log));
    return AdminGate(
      min: UserRole.moderator,
      child: DetailScaffold(
        children: [
          const AdminTitle('Moderation log', subtitle: 'Every admin and moderator action, newest first.'),
          if (log.isEmpty) Text('Nothing yet.', style: AppText.sub(context, size: 14)),
          for (final e in log)
            AdminRow(
              title: '${e.actorName} · ${e.action}',
              subtitle: [
                '${e.targetType} ${e.targetId}',
                if (e.note.isNotEmpty) e.note,
                '${Format.shortDate(e.at)} ${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}',
              ].join(' · '),
            ),
        ],
      ),
    );
  }
}
