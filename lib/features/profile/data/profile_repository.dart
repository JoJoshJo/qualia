import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import 'user_profile.dart';

abstract interface class ProfileRepository {
  /// The saved profile, or null until onboarding is finished.
  UserProfile? get currentProfile;
  Future<void> saveProfile(UserProfile profile);
  Future<void> clear();
}

/// Stores the profile on the device in shared_preferences.
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._prefs);

  static const _key = 'profile';

  final SharedPreferences _prefs;

  @override
  UserProfile? get currentProfile {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _prefs.setString(_key, jsonEncode(profile.toJson()));

  @override
  Future<void> clear() => _prefs.remove(_key);
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => MockProfileRepository(ref.watch(sharedPreferencesProvider)),
);
