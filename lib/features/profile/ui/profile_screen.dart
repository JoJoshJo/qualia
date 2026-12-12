import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../core/widgets/glass_bottom_nav.dart';
import '../../../core/widgets/frost_header.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../admin/data/admin_providers.dart';
import '../../admin/data/roles.dart';
import '../../admin/state/admin_controller.dart';
import '../../admin/ui/admin_hub_page.dart';
import '../../auth/data/app_user.dart';
import '../../auth/data/session.dart';
import '../../book_club/state/club_local.dart';
import '../../journal/state/journal_controller.dart';
import '../../saved/saved_controller.dart';
import '../../settings/state/account.dart';
import '../../settings/state/settings.dart';
import '../../settings/ui/about_page.dart';
import 'profile_stats_card.dart';
import 'pull_cord/pull_cord.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedCount = ref.watch(clubLocalProvider.select((s) => s.blocked.length));
    final savedCount = ref.watch(savedProvider.select((s) => s.length));
    final session = ref.watch(sessionProvider);
    final role = ref.watch(currentRoleProvider);
    final profile = session.profile;
    final user = session.user;
    if (profile == null || user == null) return const SizedBox.shrink();

    final method = switch (user.method) {
      SignInMethod.apple => 'Apple',
      SignInMethod.google => 'Google',
      SignInMethod.email => 'email',
    };
    final themeMode = ref.watch(themeModeProvider);
    final motion = ref.watch(motionSettingProvider);
    final c = context.colors;

    Widget gap([double h = 12]) => SizedBox(height: h);
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 28, bottom: 10),
          child: Text(title, style: AppText.sub(context)),
        );

    return Stack(
      children: [
        FrostHeaderScope(
          title: 'Profile',
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 24,
              20,
              GlassBottomNav.barHeight + GlassBottomNav.margin * 2 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Center(child: QualiaAvatar(photo: profile.photo, name: profile.displayName, size: 104)),
              gap(18),
              Text(profile.displayName, textAlign: TextAlign.center, style: AppText.display(size: 30)),
              gap(4),
              Text(
                '@${profile.username}',
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: c.textSecondary),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: () => context.push(Routes.editProfile),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit profile'),
                ),
              ),
              gap(10),
              const ProfileStatsCard(),
              gap(),
              SettingsRow(
                icon: Icons.edit_note_rounded,
                label: 'Journal',
                detail: 'Private',
                onTap: () => context.push(Routes.journal),
              ),
              gap(),
              SettingsRow(icon: Icons.insights_rounded, label: 'Progress', onTap: () => context.push(Routes.progress)),
              gap(),
              SettingsRow(
                icon: Icons.bookmark_border_rounded,
                label: 'Saved',
                detail: savedCount > 0 ? '$savedCount' : null,
                onTap: () => context.push(Routes.saved),
              ),
              if (role.atLeast(UserRole.moderator)) ...[
                gap(),
                _AdminRow(role: role),
              ],
              section('Interests'),
              Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [for (final interest in profile.interests) QualiaPill(label: interest, active: true)],
              ),
              section('Settings'),
              _Choice(
                icon: Icons.contrast_rounded,
                label: 'Appearance',
                options: [
                  for (final (mode, label) in const [
                    (ThemeMode.system, 'System'),
                    (ThemeMode.dark, 'Dark'),
                    (ThemeMode.light, 'Light'),
                  ])
                    (label, themeMode == mode, () => ref.read(themeModeProvider.notifier).set(mode)),
                ],
              ),
              gap(),
              _Choice(
                icon: Icons.motion_photos_off_outlined,
                label: 'Reduce motion',
                hint: 'Simple fades instead of movement.',
                options: [
                  for (final (m, label) in const [
                    (MotionSetting.system, 'Phone setting'),
                    (MotionSetting.reduced, 'On'),
                  ])
                    (label, motion == m, () => ref.read(motionSettingProvider.notifier).set(m)),
                ],
              ),
              gap(),
              SettingsRow(
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                onTap: () => context.push(Routes.notifications),
              ),
              gap(),
              SettingsRow(
                icon: Icons.block_rounded,
                label: 'Blocked users',
                detail: blockedCount > 0 ? '$blockedCount' : null,
                onTap: () => context.push(Routes.blockedUsers),
              ),
              gap(),
              SettingsRow(
                icon: Icons.delete_sweep_outlined,
                label: 'Delete all my journal entries',
                onTap: () => confirmDeleteJournal(context, ref),
              ),
              section('About'),
              for (final (i, doc) in AboutDoc.values.indexed) ...[
                if (i > 0) gap(),
                SettingsRow(
                  icon: switch (doc) {
                    AboutDoc.terms => Icons.description_outlined,
                    AboutDoc.privacy => Icons.lock_outline_rounded,
                    AboutDoc.rules => Icons.favorite_outline_rounded,
                    AboutDoc.contact => Icons.mail_outline_rounded,
                  },
                  label: doc.title,
                  onTap: () => context.push(Routes.about(doc.name)),
                ),
              ],
              const VersionTapper(),
              section('Account'),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_outlined, color: c.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Signed in with $method', style: AppText.body(weight: FontWeight.w500)),
                          if (user.email != null) Text(user.email!, style: AppText.sub(context)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              gap(),
              SettingsRow(
                icon: Icons.logout_rounded,
                label: 'Sign out',
                onTap: () => confirmSignOut(context, ref),
              ),
              gap(),
              SettingsRow(
                icon: Icons.person_remove_outlined,
                label: 'Delete account',
                danger: true,
                onTap: () => confirmDeleteAccount(context, ref),
              ),
            ],
          ),
        ),
        // Light switch, top-right corner.
        const Positioned.fill(child: PullCordLayer()),
      ],
    );
  }
}

/// A tappable settings row with an optional detail on the right.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: danger ? c.error : c.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: AppText.body(weight: FontWeight.w500, color: danger ? c.error : null)),
          ),
          if (detail != null) Text(detail!, style: AppText.sub(context)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ],
      ),
    );
  }
}

/// Gold shield row, moderators and admins only.
class _AdminRow extends ConsumerWidget {
  const _AdminRow({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final open = ref.watch(openReportCountProvider);
    return GlassCard(
      key: const ValueKey('profile-admin'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      borderColor: c.highlightBorder,
      onTap: () => context.push(Routes.admin),
      child: Row(
        children: [
          ShaderMask(
            shaderCallback: (r) => c.gold.createShader(r),
            child: const Icon(Icons.shield_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(role == UserRole.admin ? 'Admin' : 'Moderation',
                style: AppText.body(weight: FontWeight.w500)),
          ),
          if (open > 0) Text('$open open', style: AppText.body(size: 13, color: c.accent)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ],
      ),
    );
  }
}

/// A settings card with pill choices.
class _Choice extends StatelessWidget {
  const _Choice({required this.icon, required this.label, required this.options, this.hint});

  final IconData icon;
  final String label;
  final String? hint;
  final List<(String, bool, VoidCallback)> options;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: context.colors.accent),
              const SizedBox(width: 12),
              Text(label, style: AppText.body(weight: FontWeight.w500)),
            ],
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(hint!, style: AppText.sub(context, size: 13)),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final (l, active, onTap) in options) QualiaPill(label: l, active: active, onTap: onTap)],
          ),
        ],
      ),
    );
  }
}

Future<bool> _ask(BuildContext context, String title, String body, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final ok = await _ask(
    context,
    'Sign out?',
    'Everything is kept only on this phone for now, so signing out removes your '
        'profile, journal, plan, progress and saved items from it.',
    'Sign out',
  );
  // The router redirect returns us to /welcome.
  if (ok) await ref.read(accountActionsProvider).signOut();
}

/// Apple requires account deletion in the app. Asks twice.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  if (!await _ask(
    context,
    'Delete your account?',
    'This deletes your profile, journal, plan, progress, saved items and book club posts.',
    'Continue',
  )) {
    return;
  }
  if (!context.mounted) return;
  if (!await _ask(context, 'Are you sure?', 'This can\'t be undone.', 'Delete account')) return;
  await ref.read(accountActionsProvider).deleteAccount();
}

/// Settings → "Delete all my journal entries". Asks twice.
Future<void> confirmDeleteJournal(BuildContext context, WidgetRef ref) async {
  final count = ref.read(journalProvider).length;
  if (count == 0) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your journal is already empty.')));
    return;
  }
  final entries = count == 1 ? '1 entry' : '$count entries';
  if (!await _ask(context, 'Delete all journal entries?', 'This deletes $entries from this phone.', 'Continue')) {
    return;
  }
  if (!context.mounted) return;
  if (!await _ask(context, 'Are you sure?', 'They can\'t be recovered.', 'Delete all')) return;
  await ref.read(journalProvider.notifier).deleteAll();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Journal entries deleted.')));
  }
}
