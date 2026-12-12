import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';
import '../../core/storage/safe_json.dart';
import '../player/state/sleep_timer_controller.dart' show clockProvider;

enum SavedKind { episode, audio }

/// A saved episode or one of Stan's audios. Kept on the phone.
class SavedItem {
  const SavedItem(this.kind, this.id, this.savedAt);

  factory SavedItem.fromJson(Map<String, Object?> j) => SavedItem(
        SavedKind.values.byName(j['kind']! as String),
        j['id']! as String,
        DateTime.parse(j['savedAt']! as String),
      );

  final SavedKind kind;
  final String id;
  final DateTime savedAt;

  Map<String, Object?> toJson() => {'kind': kind.name, 'id': id, 'savedAt': savedAt.toIso8601String()};
}

/// Saved items, most recently saved first.
class SavedController extends Notifier<List<SavedItem>> {
  static const key = 'saved';

  @override
  List<SavedItem> build() {
    // Bad entries are dropped; unreadable data reads as nothing saved.
    final raw = SafeJson.string(ref.watch(sharedPreferencesProvider), key);
    return SafeJson.list(raw, SavedItem.fromJson) ?? const [];
  }

  bool isSaved(SavedKind kind, String id) => state.any((s) => s.kind == kind && s.id == id);

  /// Save or unsave. Returns whether it's saved now.
  Future<bool> toggle(SavedKind kind, String id) async {
    final saved = isSaved(kind, id);
    state = saved
        ? [for (final s in state) if (!(s.kind == kind && s.id == id)) s]
        : [SavedItem(kind, id, ref.read(clockProvider)()), ...state];
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode([for (final s in state) s.toJson()]));
    return !saved;
  }
}

final savedProvider = NotifierProvider<SavedController, List<SavedItem>>(SavedController.new);

/// Bookmark for a detail page.
class SaveButton extends ConsumerWidget {
  const SaveButton({super.key, required this.kind, required this.id});

  final SavedKind kind;
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedProvider.select((l) => l.any((s) => s.kind == kind && s.id == id)));
    final c = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: () async {
        final now = await ref.read(savedProvider.notifier).toggle(kind, id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(now ? 'Saved to your profile.' : 'Removed from saved.')));
      },
      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: saved ? c.primary : null),
      label: Text(saved ? 'Saved' : 'Save'),
    );
  }
}
