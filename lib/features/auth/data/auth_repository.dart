import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import 'app_user.dart';

abstract interface class AuthRepository {
  /// The account saved on this device, or null when signed out.
  AppUser? get currentUser;

  Future<AppUser> signInWithApple();
  Future<AppUser> signInWithGoogle();
  Future<AppUser> signUpWithEmail({required String email, required String password});
  Future<AppUser> logInWithEmail({required String email, required String password});
  Future<void> signOut();
}

/// Signs in instantly to a fake user and remembers it in shared_preferences.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._prefs, {this.delay = const Duration(milliseconds: 450)});

  static const _key = 'auth.user';

  final SharedPreferences _prefs;

  /// Simulated network latency so loading states are visible.
  final Duration delay;

  @override
  AppUser? get currentUser {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  Future<AppUser> _signIn(SignInMethod method, {String? email}) async {
    await Future<void>.delayed(delay);
    final user = AppUser(
      id: 'mock-${DateTime.now().millisecondsSinceEpoch}',
      method: method,
      email: email ?? 'you@example.com',
    );
    await _prefs.setString(_key, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<AppUser> signInWithApple() => _signIn(SignInMethod.apple);

  @override
  Future<AppUser> signInWithGoogle() => _signIn(SignInMethod.google);

  @override
  Future<AppUser> signUpWithEmail({required String email, required String password}) =>
      _signIn(SignInMethod.email, email: email.trim());

  @override
  Future<AppUser> logInWithEmail({required String email, required String password}) =>
      _signIn(SignInMethod.email, email: email.trim());

  @override
  Future<void> signOut() => _prefs.remove(_key);
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(ref.watch(sharedPreferencesProvider)),
);
