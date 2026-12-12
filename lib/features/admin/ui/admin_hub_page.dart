import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../../auth/data/session.dart';
import '../../breathing/data/practice_log.dart';
import '../data/admin_state.dart';
import '../data/roles.dart';
import '../state/admin_controller.dart';
import 'admin_club_pages.dart';
import 'admin_common.dart';
import 'moderation_pages.dart';

typedef AdminStats = ({int members, int plays, int posts, int openReports});

/// The last 7 days. Plays: Stan's audio and episodes from the practice
/// log (this phone, for now). Posts: every visible club post.
final adminStatsProvider = FutureProvider<AdminStats>((ref) async {
  final now = ref.watch(clockProvider)();
  final since = now.subtract(const Duration(days: 7));
  final sessions = ref.watch(practiceSessionsProvider);
  final posts = await ref.watch(allPostsProvider.future);
  final removed = ref.watch(adminProvider.select((a) => a.removedPosts));
  return (
    members: ref.watch(membersProvider).length,
    plays: sessions
        .where((s) => (s.type == 'audio' || s.type == 'episode') && s.date.isAfter(since))
        .length,
    posts: posts.values
        .where((p) => !p.post.deleted && !removed.contains(p.post.id) && p.post.postedAt.isAfter(since))
        .length,
    openReports: ref.watch(openReportCountProvider),
  );
});

/// Profile → Admin. Admins see everything; moderators see Reports,
/// Members and the log.
class AdminHubPage extends ConsumerWidget {
  const AdminHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentRoleProvider);
    final admin = role == UserRole.admin;
    final state = ref.watch(adminProvider);
    final open = ref.watch(openReportCountProvider);
    final drafts = state.audio.where((a) => a.isDraft).length;
    final recs = ref.watch(allRecommendationsProvider).where((r) => r.status == RecStatus.fresh).length;
    final poll = ref.watch(activePollProvider).value;

    Widget row(String key, IconData icon, String label, String route, {String? detail}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _HubRow(key: ValueKey('admin-$key'), icon: icon, label: label, detail: detail, onTap: () => context.push(route)),
        );

    return AdminGate(
      min: UserRole.moderator,
      child: DetailScaffold(
        children: [
          AdminTitle(admin ? 'Admin' : 'Moderation', subtitle: 'Signed in as ${role.label.toLowerCase()}.'),
          if (admin) ...[
            const _StatsCard(),
            Text('Audio', style: AppText.display(size: 22)),
            row('audio', Icons.graphic_eq_rounded, 'Stan\'s audio', Routes.adminAudio,
                detail: drafts > 0 ? '$drafts draft${drafts == 1 ? '' : 's'}' : null),
            Text('Book club', style: AppText.display(size: 22)),
            Column(
              children: [
                row('threads', Icons.forum_outlined, 'Threads', Routes.adminThreads),
                row('book', Icons.menu_book_outlined, 'This month\'s book', Routes.adminBook),
                row('votes', Icons.how_to_vote_outlined, 'Votes', Routes.adminVotes,
                    detail: poll != null && poll.closesAt.isAfter(ref.watch(clockProvider)()) ? 'Open' : null),
                row('recs', Icons.lightbulb_outline_rounded, 'Recommendations', Routes.adminRecs,
                    detail: recs > 0 ? '$recs new' : null),
              ],
            ),
          ],
          Text('Moderation', style: AppText.display(size: 22)),
          Column(
            children: [
              row('reports', Icons.flag_outlined, 'Reports', Routes.adminReports, detail: open > 0 ? '$open open' : null),
              row('members', Icons.people_outline_rounded, 'Members', Routes.adminMembers),
              row('log', Icons.receipt_long_outlined, 'Moderation log', Routes.adminLog),
            ],
          ),
        ],
      ),
    );
  }
}

class _HubRow extends StatelessWidget {
  const _HubRow({super.key, required this.icon, required this.label, required this.onTap, this.detail});

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: c.accent),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.body(weight: FontWeight.w500))),
          if (detail != null) Text(detail!, style: AppText.body(size: 13, color: c.accent)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ],
      ),
    );
  }
}

class _StatsCard extends ConsumerWidget {
  const _StatsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(adminStatsProvider).value;
    Widget stat(String label, int? v) => Expanded(
          child: Semantics(
            label: '$label: ${v ?? 0}',
            excludeSemantics: true,
            child: Column(
              children: [
                Text('${v ?? '–'}', style: AppText.display(size: 28, color: context.colors.accent)),
                const SizedBox(height: 2),
                Text(label, textAlign: TextAlign.center, style: AppText.sub(context, size: 12)),
              ],
            ),
          ),
        );
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          Row(
            children: [
              stat('Members', s?.members),
              stat('Plays this week', s?.plays),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              stat('Posts this week', s?.posts),
              stat('Open reports', s?.openReports),
            ],
          ),
          const SizedBox(height: 10),
          Text('Plays are from this phone until the server is in.', style: AppText.sub(context, size: 11)),
        ],
      ),
    );
  }
}

/// Profile → About → tap the version 7 times. Sets the mock role for
/// testing. Remove before launch (roles come from the server then).
class VersionTapper extends ConsumerStatefulWidget {
  const VersionTapper({super.key});

  static const version = 'Version 1.0.0 (1)';

  @override
  ConsumerState<VersionTapper> createState() => _VersionTapperState();
}

class _VersionTapperState extends ConsumerState<VersionTapper> {
  int _taps = 0;

  Future<void> _tap() async {
    if (++_taps < 7) return;
    _taps = 0;
    final current = ref.read(currentRoleProvider);
    final role = await showModalBottomSheet<UserRole>(
      context: context,
      backgroundColor: context.colors.surface,
      builder: (s) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text('Developer: test role', style: AppText.display(size: 22)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('Only on this phone. Removed before launch.', style: AppText.sub(context, size: 13)),
            ),
            for (final r in UserRole.values)
              ListTile(
                title: Text(r.label),
                trailing: r == current ? Icon(Icons.check_rounded, color: context.colors.accent) : null,
                onTap: () => Navigator.pop(s, r),
              ),
          ],
        ),
      ),
    );
    if (role == null || role == current || !mounted) return;
    final p = ref.read(sessionProvider).profile;
    if (p == null) return;
    await ref.read(sessionProvider.notifier).updateProfile(p.copyWith(role: role));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('You\'re now ${role.label.toLowerCase()} on this phone.')));
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(VersionTapper.version, textAlign: TextAlign.center, style: AppText.sub(context, size: 12)),
        ),
      );
}
