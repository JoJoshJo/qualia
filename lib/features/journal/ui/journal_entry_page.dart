import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../data/journal_models.dart';
import '../state/journal_controller.dart';

/// What a new entry starts with (from a finish screen).
class JournalEntryArgs {
  const JournalEntryArgs({this.entryId, this.prompt, this.sessionId, this.sessionLabel});

  /// Open this saved entry instead of a new one.
  final String? entryId;
  final String? prompt;
  final String? sessionId;
  final String? sessionLabel;
}

/// Write or edit an entry: optional mood, optional prompt on top, text
/// with no limit. Saves while typing (and on leaving).
class JournalEntryPage extends ConsumerStatefulWidget {
  const JournalEntryPage({super.key, this.args = const JournalEntryArgs()});

  final JournalEntryArgs args;

  static const autosaveDelay = Duration(milliseconds: 600);

  @override
  ConsumerState<JournalEntryPage> createState() => _JournalEntryPageState();
}

class _JournalEntryPageState extends ConsumerState<JournalEntryPage> {
  late final JournalController _journal = ref.read(journalProvider.notifier);
  late JournalEntry _entry;
  late final TextEditingController _text;
  late final bool _isNew;
  Timer? _debounce;
  bool _deleted = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final a = widget.args;
    final existing = a.entryId == null ? null : _journal.byId(a.entryId!);
    _isNew = existing == null;
    _entry = existing ??
        _journal.draft(prompt: a.prompt, sessionId: a.sessionId, sessionLabel: a.sessionLabel);
    _text = TextEditingController(text: _entry.body);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (!_deleted) _journal.save(_entry);
    _text.dispose();
    super.dispose();
  }

  void _changed({String? body, Mood? mood, bool clearMood = false}) {
    _entry = _entry.copyWith(body: body, mood: mood, clearMood: clearMood);
    _debounce?.cancel();
    _debounce = Timer(JournalEntryPage.autosaveDelay, () async {
      await _journal.save(_entry);
      if (mounted) setState(() => _saved = !_entry.isBlank);
    });
    setState(() => _saved = false);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text('It will be gone from your journal. This can\'t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _deleted = true;
    _debounce?.cancel();
    await _journal.delete(_entry.id);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = _entry;
    final stored = ref.watch(journalProvider.select((l) => l.any((x) => x.id == e.id)));
    return DetailScaffold(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: c.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${Format.relative(e.createdAt)} · only you can see this',
                    style: AppText.body(size: 12, color: c.accent),
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _saved ? 1 : 0,
                  child: Text('Saved', style: AppText.sub(context, size: 12)),
                ),
              ],
            ),
            if (e.sessionLabel != null) ...[
              const SizedBox(height: 6),
              Text('After ${e.sessionLabel}', style: AppText.sub(context, size: 13)),
            ],
            const SizedBox(height: 10),
            Text(e.prompt ?? (_isNew ? 'New entry' : 'Journal entry'), style: AppText.display(size: 30)),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How are you feeling? (optional)', style: AppText.sub(context, size: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 8,
              children: [
                for (final m in Mood.values)
                  QualiaPill(
                    label: m.label,
                    active: e.mood == m,
                    onTap: () => e.mood == m ? _changed(clearMood: true) : _changed(mood: m),
                  ),
              ],
            ),
          ],
        ),
        TextField(
          key: const ValueKey('journal-text'),
          controller: _text,
          autofocus: _isNew,
          minLines: 8,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (t) => _changed(body: t),
          style: AppText.body(size: 16).copyWith(height: 1.6),
          decoration: InputDecoration(
            hintText: 'Write anything. There\'s no wrong answer.',
            hintStyle: AppText.body(size: 16, color: c.textSubtle),
            border: InputBorder.none,
          ),
        ),
        if (stored)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _delete,
              style: TextButton.styleFrom(foregroundColor: c.textSecondary),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Delete entry'),
            ),
          ),
      ],
    );
  }
}
