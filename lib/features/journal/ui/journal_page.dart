import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../mock/mock_assets.dart';
import '../data/journal_models.dart';
import '../state/journal_controller.dart';
import 'journal_entry_page.dart';

/// Profile → Journal: entries newest first, with search. Private.
class JournalPage extends ConsumerStatefulWidget {
  const JournalPage({super.key});

  @override
  ConsumerState<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends ConsumerState<JournalPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = ref.watch(journalProvider);
    final shown = JournalController.search(all, _query);
    return DetailScaffold(
      bottomBar: GoldButton(
        label: 'New entry',
        icon: Icons.edit_note_rounded,
        expand: true,
        onPressed: () => context.push(Routes.journalEntry, extra: const JournalEntryArgs()),
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: c.accent),
                const SizedBox(width: 6),
                Text('Private', style: AppText.body(size: 12, color: c.accent)),
              ],
            ),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text('Journal', style: AppText.display(size: 34))),
          ],
        ),
        if (all.isEmpty)
          const _Empty()
        else ...[
          TextField(
            onChanged: (q) => setState(() => _query = q),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search your journal',
              prefixIcon: Icon(Icons.search_rounded, color: c.textSecondary),
              filled: true,
              fillColor: c.glassFill,
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          ),
          if (shown.isEmpty)
            Text('Nothing matches "${_query.trim()}".', style: AppText.sub(context, size: 14))
          else
            for (final e in shown) EntryTile(key: ValueKey(e.id), entry: e),
        ],
      ],
    );
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = entry;
    final line = e.firstLine.isNotEmpty ? e.firstLine : (e.prompt ?? 'No words, just a feeling');
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      onTap: () => context.push(Routes.journalEntry, extra: JournalEntryArgs(entryId: e.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${Format.relative(e.createdAt)} · ${_time(e.createdAt)}',
                  style: AppText.sub(context, size: 12),
                ),
              ),
              if (e.mood != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.highlightBorder),
                  ),
                  child: Text(e.mood!.label, style: AppText.body(size: 12, color: c.accent)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(line, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.body(size: 15)),
        ],
      ),
    );
  }

  static String _time(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(aspectRatio: 4 / 3, child: Image.asset(Photos.empty2, fit: BoxFit.cover)),
        ),
        const SizedBox(height: 18),
        Text(
          'Your thoughts live here.\nOnly you can see them.',
          textAlign: TextAlign.center,
          style: AppText.display(size: 22),
        ),
      ],
    );
  }
}
