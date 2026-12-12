import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../data/roles.dart';
import '../state/admin_controller.dart';

/// Shows [child] only to [min] and above; others get a plain notice (the
/// actions check the role again anyway).
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key, required this.min, required this.child});

  final UserRole min;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentRoleProvider).atLeast(min)) return child;
    return DetailScaffold(
      children: [
        Text('Admin', style: AppText.display(size: 34)),
        Text('This is only for ${min == UserRole.admin ? 'admins' : 'moderators and admins'}.',
            style: AppText.body(size: 15, color: context.colors.textSecondary)),
      ],
    );
  }
}

/// Runs an admin action; problems (no permission, missing fields) show as
/// a snackbar instead of failing silently. Returns whether it worked.
Future<bool> runAdmin(BuildContext context, Future<void> Function() action, {String? done}) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String m) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
  try {
    await action();
    if (done != null) say(done);
    return true;
  } on AdminDenied catch (e) {
    say('Only ${e.needed == UserRole.admin ? 'admins' : 'moderators'} can do that.');
  } on ArgumentError catch (e) {
    say('${e.message}');
  } on StateError catch (e) {
    say(e.message);
  } on FormatException catch (e) {
    say(e.message);
  }
  return false;
}

Future<bool> confirm(BuildContext context, String title, String body, String action) async =>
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

/// Page title with a small gold "Admin" eyebrow.
class AdminTitle extends StatelessWidget {
  const AdminTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 14, color: context.colors.accent),
              const SizedBox(width: 6),
              Text('Admin', style: AppText.body(size: 12, color: context.colors.accent)),
            ],
          ),
          const SizedBox(height: 4),
          Text(title, style: AppText.display(size: 32)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: AppText.body(size: 14, color: context.colors.textSecondary)),
          ],
        ],
      );
}

/// A small status tag: Draft, Published, Pinned, Locked, Open…
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: strong ? c.accent.withValues(alpha: 0.18) : null,
        border: Border.all(color: strong ? c.highlightBorder : c.glassBorder),
      ),
      child: Text(label, style: AppText.body(size: 11, color: strong ? c.accent : c.textSecondary)),
    );
  }
}

/// A glass row with title, subtitle, tags and trailing actions.
class AdminRow extends StatelessWidget {
  const AdminRow({
    super.key,
    required this.title,
    this.subtitle,
    this.tags = const [],
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final List<Widget> tags;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        onTap: onTap,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(size: 15, weight: FontWeight.w500)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppText.sub(context, size: 12)),
                  ],
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 4, children: tags),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

InputDecoration adminField(BuildContext context, String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: context.colors.glassFill,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: context.colors.glassBorder),
      ),
    );
