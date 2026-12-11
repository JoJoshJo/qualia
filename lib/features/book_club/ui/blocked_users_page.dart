import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../state/club_local.dart';

/// Profile → Settings → Blocked users: undo a block.
class BlockedUsersPage extends ConsumerWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked = ref.watch(clubLocalProvider.select((s) => s.blocked));
    return DetailScaffold(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: AppText.body(size: 12, color: context.colors.accent)),
            const SizedBox(height: 4),
            Text('Blocked users', style: AppText.display(size: 32)),
            const SizedBox(height: 6),
            Text(
              'You don\'t see their posts or replies. Unblock to see them again.',
              style: AppText.body(size: 15, color: context.colors.textSecondary),
            ),
          ],
        ),
        if (blocked.isEmpty)
          Text('You haven\'t blocked anyone.', style: AppText.sub(context, size: 14))
        else
          for (final e in blocked.entries)
            GlassCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              radius: 20,
              child: Row(
                children: [
                  QualiaAvatar(name: e.value, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Text(e.value, style: AppText.body(weight: FontWeight.w500))),
                  TextButton(
                    onPressed: () => ref.read(clubLocalProvider.notifier).unblock(e.key),
                    child: Text('Unblock ${e.value}'),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
