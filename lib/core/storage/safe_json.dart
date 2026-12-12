import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Reads saved JSON without ever throwing: unreadable values come back as
/// null and bad entries in a list are dropped, so corrupted data can't
/// crash the app on launch.
abstract final class SafeJson {
  /// [prefs]' string at [key], or null when it's missing or not a string.
  static String? string(SharedPreferences prefs, String key) {
    try {
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  /// [prefs]' string list at [key], or null when missing or of another type.
  static List<String>? stringList(SharedPreferences prefs, String key) {
    try {
      return prefs.getStringList(key);
    } catch (_) {
      return null;
    }
  }

  /// A JSON object, or null.
  static Map<String, Object?>? map(String? raw) {
    if (raw == null) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map ? v.cast<String, Object?>() : null;
    } catch (_) {
      return null;
    }
  }

  /// A JSON list of objects parsed with [parse]; entries that fail are
  /// dropped. Null when [raw] isn't a JSON list at all.
  static List<T>? list<T>(String? raw, T Function(Map<String, Object?>) parse) {
    if (raw == null) return null;
    final Object? v;
    try {
      v = jsonDecode(raw);
    } catch (_) {
      return null;
    }
    if (v is! List) return null;
    return [
      for (final e in v)
        if (_parse(e, parse) case final T t) t,
    ];
  }

  /// One object parsed with [parse], or null.
  static T? one<T>(Object? e, T Function(Map<String, Object?>) parse) => _parse(e, parse);

  static T? _parse<T>(Object? e, T Function(Map<String, Object?>) parse) {
    if (e is! Map) return null;
    try {
      return parse(e.cast<String, Object?>());
    } catch (_) {
      return null;
    }
  }
}
