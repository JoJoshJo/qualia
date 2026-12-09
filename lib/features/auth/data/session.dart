import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/data/profile_repository.dart';
import '../../profile/data/user_profile.dart';
import 'app_user.dart';
import 'auth_repository.dart';

/// Who is signed in and whether they finished onboarding.
class Session {
  const Session({this.user, this.profile});

  final AppUser? user;
  final UserProfile? profile;

  bool get signedIn => user != null;
  bool get onboarded => signedIn && profile != null;
}

class SessionController extends Notifier<Session> {
  AuthRepository get _auth => ref.read(authRepositoryProvider);
  ProfileRepository get _profiles => ref.read(profileRepositoryProvider);

  /// Read synchronously from the device, so relaunching skips straight in.
  @override
  Session build() {
    final user = ref.watch(authRepositoryProvider).currentUser;
    if (user == null) return const Session();
    return Session(user: user, profile: ref.watch(profileRepositoryProvider).currentProfile);
  }

  Future<void> signInWithApple() async => _signedIn(await _auth.signInWithApple());

  Future<void> signInWithGoogle() async => _signedIn(await _auth.signInWithGoogle());

  Future<void> signUpWithEmail(String email, String password) async =>
      _signedIn(await _auth.signUpWithEmail(email: email, password: password));

  Future<void> logInWithEmail(String email, String password) async =>
      _signedIn(await _auth.logInWithEmail(email: email, password: password));

  void _signedIn(AppUser user) =>
      state = Session(user: user, profile: _profiles.currentProfile);

  Future<void> completeOnboarding(UserProfile profile) async {
    await _profiles.saveProfile(profile);
    state = Session(user: state.user, profile: profile);
  }

  /// Clears everything stored on the device.
  Future<void> signOut() async {
    await _auth.signOut();
    await _profiles.clear();
    state = const Session();
  }
}

final sessionProvider = NotifierProvider<SessionController, Session>(SessionController.new);
