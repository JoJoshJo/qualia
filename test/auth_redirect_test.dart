import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/auth_redirect.dart';
import 'package:qualia/core/router/routes.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/auth/data/auth_repository.dart';
import 'package:qualia/features/auth/data/session.dart';
import 'package:qualia/features/profile/data/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('authRedirect', () {
    String? go(String location, {bool signedIn = false, bool onboarded = false}) =>
        authRedirect(location: location, signedIn: signedIn, onboarded: onboarded);

    const tabs = [Routes.home, Routes.explore, Routes.community, Routes.profile];

    test('signed out: app screens go to /welcome', () {
      for (final tab in [...tabs, Routes.onboarding]) {
        expect(go(tab), Routes.welcome, reason: tab);
      }
    });

    test('signed out: welcome, sign up and log in are allowed', () {
      for (final r in Routes.authRoutes) {
        expect(go(r), isNull, reason: r);
      }
    });

    test('signed in, not onboarded: everything goes to /onboarding', () {
      for (final r in [...tabs, ...Routes.authRoutes]) {
        expect(go(r, signedIn: true), Routes.onboarding, reason: r);
      }
      expect(go(Routes.onboarding, signedIn: true), isNull);
    });

    test('onboarded: tabs allowed, auth + onboarding go Home', () {
      for (final tab in tabs) {
        expect(go(tab, signedIn: true, onboarded: true), isNull, reason: tab);
      }
      for (final r in [...Routes.authRoutes, Routes.onboarding]) {
        expect(go(r, signedIn: true, onboarded: true), Routes.home, reason: r);
      }
    });
  });

  group('Session persistence', () {
    Future<ProviderContainer> launch() async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(
          MockAuthRepository(prefs, delay: Duration.zero),
        ),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('sign in → onboard → relaunch → sign out', () async {
      var app = await launch();
      expect(app.read(sessionProvider).signedIn, isFalse);

      await app.read(sessionProvider.notifier).signInWithGoogle();
      expect(app.read(sessionProvider).signedIn, isTrue);
      expect(app.read(sessionProvider).onboarded, isFalse);

      await app.read(sessionProvider.notifier).completeOnboarding(UserProfile(
            displayName: 'J Lawson',
            username: 'j_lawson',
            interests: const ['Meditation', 'Books', 'Art'],
            termsAcceptedAt: DateTime.utc(2026, 12, 5),
          ));
      expect(app.read(sessionProvider).onboarded, isTrue);

      // Relaunch: a fresh container reads the same on-device prefs.
      app = await launch();
      final session = app.read(sessionProvider);
      expect(session.onboarded, isTrue);
      expect(session.profile!.firstName, 'J');
      expect(session.profile!.interests, ['Meditation', 'Books', 'Art']);

      await app.read(sessionProvider.notifier).signOut();
      expect(app.read(sessionProvider).signedIn, isFalse);

      app = await launch();
      expect(app.read(sessionProvider).signedIn, isFalse);
      expect(app.read(sessionProvider).profile, isNull);
    });
  });
}
