import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_bottom_nav.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../auth/data/app_user.dart';
import '../../auth/data/session.dart';
import '../../book_club/state/club_local.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../journal/state/journal_controller.dart';
import 'profile_stats_card.dart';
import 'pull_cord/pull_cord.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your profile and interests are only stored on this phone for now, '
          'so signing out clears them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: AppText.body(color: context.colors.textSecondary)),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (ok ?? false) {
      // The router redirect returns us to /welcome.
      await ref.read(sessionProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedCount = ref.watch(clubLocalProvider.select((s) => s.blocked.length));
    final session = ref.watch(sessionProvider);
    final profile = session.profile;
    final user = session.user;
    if (profile == null || user == null) return const SizedBox.shrink();

    final method = switch (user.method) {
      SignInMethod.apple => 'Apple',
      SignInMethod.google => 'Google',
      SignInMethod.email => 'email',
    };

    final themeMode = ref.watch(themeModeProvider);

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              24,
              20,
              GlassBottomNav.barHeight +
                  GlassBottomNav.margin * 2 +
                  MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Center(
                child: QualiaAvatar(photo: profile.photo, name: profile.displayName, size: 104),
              ),
              const SizedBox(height: 18),
              Text(
                profile.displayName,
                textAlign: TextAlign.center,
                style: AppText.display(size: 30),
              ),
              const SizedBox(height: 4),
              Text(
                '@${profile.username}',
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: context.colors.textSecondary),
              ),
              const SizedBox(height: 22),
              const ProfileStatsCard(),
              const SizedBox(height: 12),
              _Row(
                icon: Icons.edit_note_rounded,
                label: 'Journal',
                detail: 'Private',
                onTap: () => context.push(Routes.journal),
              ),
              const SizedBox(height: 12),
              _Row(
                icon: Icons.insights_rounded,
                label: 'Progress',
                onTap: () => context.push(Routes.progress),
              ),
              const SizedBox(height: 28),
              Text('Interests', style: AppText.sub(context)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  for (final interest in profile.interests)
                    QualiaPill(label: interest, active: true),
                ],
              ),
              const SizedBox(height: 28),
              Text('Settings', style: AppText.sub(context)),
              const SizedBox(height: 10),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.contrast_rounded, color: context.colors.accent),
                        const SizedBox(width: 12),
                        Text('Appearance', style: AppText.body(weight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final (mode, label) in const [
                          (ThemeMode.system, 'System'),
                          (ThemeMode.dark, 'Dark'),
                          (ThemeMode.light, 'Light'),
                        ]) ...[
                          if (mode != ThemeMode.system) const SizedBox(width: 8),
                          QualiaPill(
                            label: label,
                            active: themeMode == mode,
                            onTap: () => ref.read(themeModeProvider.notifier).set(mode),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                onTap: () => context.push(Routes.blockedUsers),
                child: Row(
                  children: [
                    Icon(Icons.block_rounded, color: context.colors.accent),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Blocked users', style: AppText.body(weight: FontWeight.w500))),
                    if (blockedCount > 0) Text('$blockedCount', style: AppText.sub(context)),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Row(
                icon: Icons.delete_sweep_outlined,
                label: 'Delete all my journal entries',
                onTap: () => confirmDeleteJournal(context, ref),
              ),
              const SizedBox(height: 28),
              Text('Account', style: AppText.sub(context)),
              const SizedBox(height: 10),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_outlined, color: context.colors.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Signed in with $method',
                            style: AppText.body(weight: FontWeight.w500),
                          ),
                          if (user.email != null) Text(user.email!, style: AppText.sub(context)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                onTap: () => _confirmSignOut(context, ref),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, color: context.colors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sign out',
                        style: AppText.body(weight: FontWeight.w500, color: context.colors.error),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
                  ],
                ),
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

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap, this.detail});

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: context.colors.accent),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppText.body(weight: FontWeight.w500))),
            if (detail != null) Text(detail!, style: AppText.sub(context)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: context.colors.textSecondary),
          ],
        ),
      );
}

/// Settings → "Delete all my journal entries". Asks twice.
Future<void> confirmDeleteJournal(BuildContext context, WidgetRef ref) async {
  final count = ref.read(journalProvider).length;
  if (count == 0) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your journal is already empty.')));
    return;
  }
  Future<bool> ask(String title, String body, String action) async =>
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
  final entries = count == 1 ? '1 entry' : '$count entries';
  if (!await ask('Delete all journal entries?', 'This deletes $entries from this phone.', 'Continue')) return;
  if (!context.mounted) return;
  if (!await ask('Are you sure?', 'They can\'t be recovered.', 'Delete all')) return;
  await ref.read(journalProvider.notifier).deleteAll();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Journal entries deleted.')));
  }
}
