import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';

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

  /// "breathing" for now; sounds / audio later.
  final String type;

  /// Pattern id, e.g. "box".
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

class PracticeLog {
  PracticeLog(this._prefs);

  final SharedPreferences _prefs;

  static const key = 'practice_sessions';

  /// Sessions shorter than this aren't worth recording.
  static const minSeconds = 30;

  List<PracticeSession> all() {
    final raw = _prefs.getStringList(key) ?? const [];
    return [
      for (final r in raw)
        PracticeSession.fromJson((jsonDecode(r) as Map).cast<String, Object?>()),
    ];
  }

  /// Saves [s] unless it's under [minSeconds]. Returns whether it was saved.
  Future<bool> add(PracticeSession s) async {
    if (s.seconds < minSeconds) return false;
    final raw = _prefs.getStringList(key) ?? const [];
    await _prefs.setStringList(key, [...raw, jsonEncode(s.toJson())]);
    return true;
  }
}

final practiceLogProvider = Provider((ref) => PracticeLog(ref.watch(sharedPreferencesProvider)));
