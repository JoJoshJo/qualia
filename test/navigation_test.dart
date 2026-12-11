import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/app.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/auth/data/auth_repository.dart';
import 'package:qualia/features/auth/data/session.dart';
import 'package:qualia/features/profile/data/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_audio_backend.dart';

/// Signs in + onboards on mocked storage, then pumps the real app.
Future<void> pumpSignedInApp(
  WidgetTester t, {
  bool reduceMotion = false,
  Map<String, Object> prefs = const {},
  FakeAudioBackend? audio,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final store = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(store),
    audioBackendProvider.overrideWithValue(audio ?? FakeAudioBackend()),
    ...overrides,
    authRepositoryProvider.overrideWithValue(MockAuthRepository(store, delay: Duration.zero)),
  ]);
  addTearDown(container.dispose);
  await t.runAsync(() async {
    await container.read(sessionProvider.notifier).signInWithApple();
    await container.read(sessionProvider.notifier).completeOnboarding(UserProfile(
          displayName: 'J Lawson',
          username: 'j',
          interests: const ['Books', 'Art', 'Nature'],
          termsAcceptedAt: DateTime.utc(2026, 12, 8),
        ));
  });

  t.view.physicalSize = const Size(1170, 2532);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);

  await t.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MediaQuery(
      data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduceMotion),
      child: const QualiaApp(),
    ),
  ));
  // Let mock futures resolve and entrance animations finish
  // (the breathing blob loops forever, so no pumpAndSettle).
  await t.pump();
  await t.pump(const Duration(seconds: 2));
}

Future<void> tapTab(WidgetTester t, String label) async {
  await t.tap(find.bySemanticsLabel(label));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

void main() {
  for (final reduceMotion in [false, true]) {
    testWidgets('tabs + hero detail pages work (reduce motion: $reduceMotion)', (t) async {
      await pumpSignedInApp(t, reduceMotion: reduceMotion);

      // Home layout.
      expect(find.textContaining('J'), findsWidgets);
      expect(find.text('Latest episode'), findsOneWidget);
      expect(find.text('New from Stan'), findsOneWidget);

      // Home → episode detail (Hero) → back.
      await t.tap(find.text('What is it like to be you?'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200)); // mid-flight
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Play episode'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Play episode'), findsNothing);

      // Every tab, with the fade-through.
      await tapTab(t, 'Podcast');
      expect(find.text('Episodes'), findsOneWidget);
      // Same episode lives in Home too: only the visible tab's Hero may fly.
      await t.tap(find.text('The art of doing nothing'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Play episode'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      await tapTab(t, 'Meditate');
      expect(find.text('Sounds'), findsWidgets);
      await t.tap(find.bySemanticsLabel('Rain sound'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Ambient sound'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      await tapTab(t, 'Book club');
      expect(find.text('Threads'), findsOneWidget);
      await t.tap(find.text('Open discussion'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Add to the discussion…'), findsOneWidget);
      await t.tap(find.byTooltip('Back'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));

      await tapTab(t, 'Profile');
      expect(find.text('@j'), findsOneWidget);

      // Tab state is kept: Home is still there.
      await tapTab(t, 'Home');
      expect(find.text('Latest episode'), findsOneWidget);

      expect(t.takeException(), isNull);
    });
  }
}
