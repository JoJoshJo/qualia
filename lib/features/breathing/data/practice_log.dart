import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/storage/safe_json.dart';

/// One finished practice session, kept on the phone for progress later
/// (FEATURES §9). Mirrors what a `practice_sessions` table would hold.
class PracticeSession {
  const PracticeSession({
    required this.type,
    required this.pattern,
    required this.seconds,
    required this.date,
  });

  factory PracticeSession.fromJson(Map<String, Object?> j) => PracticeSession(
        type: j['type']! as String,
        pattern: j['pattern']! as String,
        seconds: j['seconds']! as int,
        date: DateTime.parse(j['date']! as String),
      );

  /// [breathing], [sound], [audio] (Stan's audio) or [episode] (a podcast
  /// episode played to 90%; listening, not practice).
  final String type;

  static const breathing = 'breathing';
  static const sound = 'sound';
  static const audio = 'audio';
  static const episode = 'episode';

  /// Breathing, sounds and Stan's audio count as practice; episodes don't.
  bool get isPractice => type != episode;

  /// Stable id for linking a journal entry to this session.
  String get id => '$type:$pattern:${date.microsecondsSinceEpoch}';

  /// Pattern id ("box"), sound id ("rain"), audio post id or episode id.
  final String pattern;
  final int seconds;
  final DateTime date;

  Map<String, Object?> toJson() => {
        'type': type,
        'pattern': pattern,
        'seconds': seconds,
        'date': date.toIso8601String(),
      };
}

/// Notifies listeners when a session is saved (plan progress updates).
class PracticeLog extends ChangeNotifier {
  PracticeLog(this._prefs);

  final SharedPreferences _prefs;

  static const key = 'practice_sessions';

  /// Sessions shorter than this aren't worth recording.
  static const minSeconds = 30;

  List<PracticeSession> all() {
    // Bad entries are skipped, never thrown: this feeds Home and Profile.
    return [
      for (final r in SafeJson.stringList(_prefs, key) ?? const <String>[])
        ?SafeJson.one(SafeJson.map(r), PracticeSession.fromJson),
    ];
  }

  /// Saves [s] unless it's under [minSeconds]. Returns whether it was saved.
  Future<bool> add(PracticeSession s) async {
    if (s.seconds < minSeconds) return false;
    final raw = SafeJson.stringList(_prefs, key) ?? const [];
    await _prefs.setStringList(key, [...raw, jsonEncode(s.toJson())]);
    notifyListeners();
    return true;
  }
}

final practiceLogProvider = Provider((ref) {
  final log = PracticeLog(ref.watch(sharedPreferencesProvider));
  ref.onDispose(log.dispose);
  return log;
});

/// Every saved session; rebuilds when one is added.
final practiceSessionsProvider = Provider<List<PracticeSession>>((ref) {
  final log = ref.watch(practiceLogProvider);
  void changed() => ref.invalidateSelf();
  log.addListener(changed);
  ref.onDispose(() => log.removeListener(changed));
  return log.all();
});
