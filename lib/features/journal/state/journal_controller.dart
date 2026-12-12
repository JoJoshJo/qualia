import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/prefs.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/journal_models.dart';

/// Gentle questions, offered in turn after a session.
const reflectionPrompts = [
  'What did you notice?',
  'What are you carrying today?',
  'One thing you\'re grateful for',
  'How does your body feel right now?',
  'What would you like to let go of?',
];

/// The journal, newest first. Saved on the phone only; never shown
/// anywhere but the Journal.
class JournalController extends Notifier<List<JournalEntry>> {
  static const key = 'journal.entries';
  static const promptKey = 'journal.prompt_index';

  @override
  List<JournalEntry> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return const [];
    final list = [
      for (final j in jsonDecode(raw) as List) JournalEntry.fromJson((j as Map).cast<String, Object?>()),
    ];
    return _sorted(list);
  }

  static List<JournalEntry> _sorted(List<JournalEntry> l) =>
      [...l]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> _set(List<JournalEntry> list) async {
    state = _sorted(list);
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode([for (final e in state) e.toJson()]));
  }

  JournalEntry? byId(String id) => state.where((e) => e.id == id).firstOrNull;

  /// Keeps ids unique when two drafts start in the same instant.
  int _drafts = 0;

  /// A fresh, unsaved entry (saved on the first [save] with something in it).
  JournalEntry draft({String? prompt, String? sessionId, String? sessionLabel}) {
    final now = ref.read(clockProvider)();
    return JournalEntry(
      id: 'j-${now.microsecondsSinceEpoch}-${_drafts++}',
      createdAt: now,
      updatedAt: now,
      prompt: prompt,
      sessionId: sessionId,
      sessionLabel: sessionLabel,
    );
  }

  /// Insert or update [entry]. A blank entry (no text, no mood) isn't kept:
  /// clearing an entry removes it.
  Future<void> save(JournalEntry entry) async {
    final others = [for (final e in state) if (e.id != entry.id) e];
    if (entry.isBlank) {
      if (others.length != state.length) await _set(others);
      return;
    }
    final old = byId(entry.id);
    if (old != null && old.body == entry.body && old.mood == entry.mood) return;
    await _set([...others, entry.copyWith(updatedAt: ref.read(clockProvider)())]);
  }

  Future<void> delete(String id) => _set([for (final e in state) if (e.id != id) e]);

  Future<void> deleteAll() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(key);
  }

  /// The next prompt in turn; moves the rotation on.
  String nextPrompt() {
    final prefs = ref.read(sharedPreferencesProvider);
    final i = prefs.getInt(promptKey) ?? 0;
    prefs.setInt(promptKey, i + 1);
    return reflectionPrompts[i % reflectionPrompts.length];
  }

  /// Entries whose text, prompt, mood or session contain [query] (any case).
  static List<JournalEntry> search(List<JournalEntry> entries, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return entries;
    return [
      for (final e in entries)
        if ([e.body, e.prompt ?? '', e.mood?.label ?? '', e.sessionLabel ?? '']
            .any((t) => t.toLowerCase().contains(q)))
          e,
    ];
  }
}

final journalProvider = NotifierProvider<JournalController, List<JournalEntry>>(JournalController.new);
