import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/gold_blob.dart';
import '../../../core/widgets/gold_button.dart';
import '../state/journal_controller.dart';
import '../state/reflection_offer.dart';
import 'journal_entry_page.dart';

/// Open a new journal entry for [s] with the next gentle prompt on top.
void openReflection(BuildContext context, WidgetRef ref, FinishedSession s) {
  final prompt = ref.read(journalProvider.notifier).nextPrompt();
  context.push(
    Routes.journalEntry,
    extra: JournalEntryArgs(prompt: prompt, sessionId: s.sessionId, sessionLabel: s.label),
  );
}

/// Shows the small finish sheet when a sound session (5 min+) or Stan's
/// audio finishes in the background. "Not now" is always there.
class ReflectionListener extends ConsumerWidget {
  const ReflectionListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(reflectionOfferProvider, (_, next) {
      if (next == null) return;
      ref.read(reflectionOfferProvider.notifier).clear();
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        backgroundColor: context.colors.surface,
        builder: (sheet) => FinishSheet(
          session: next,
          onReflect: () {
            Navigator.pop(sheet);
            openReflection(context, ref, next);
          },
        ),
      );
    });
    return child;
  }
}

class FinishSheet extends StatelessWidget {
  const FinishSheet({super.key, required this.session, required this.onReflect});

  final FinishedSession session;
  final VoidCallback onReflect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GoldBlob(size: 72, breathe: false),
            const SizedBox(height: 18),
            Text('Well done', style: AppText.display(size: 28)),
            const SizedBox(height: 6),
            Text(
              session.title,
              textAlign: TextAlign.center,
              style: AppText.body(size: 15, color: context.colors.textSecondary),
            ),
            const SizedBox(height: 24),
            GoldButton(
              label: 'Write a reflection',
              icon: Icons.edit_note_rounded,
              expand: true,
              onPressed: onReflect,
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Not now')),
          ],
        ),
      ),
    );
  }
}
