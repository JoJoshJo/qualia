// Scroll and carousel frame timings. Run on a real device in profile mode:
//   flutter drive --profile --driver=test_driver/perf_driver.dart \
//     --target=integration_test/scroll_perf_test.dart -d <device>
// Summaries land in build/<name>.timeline_summary.json.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:qualia/app.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/auth/data/auth_repository.dart';
import 'package:qualia/features/auth/data/session.dart';
import 'package:qualia/features/player/audio/audio_backend.dart';
import 'package:qualia/features/profile/data/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/fake_audio_backend.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('scroll and drift frame timings', (t) async {
    // Mock storage, so nothing on the device is touched.
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(store),
      audioBackendProvider.overrideWithValue(FakeAudioBackend()),
      authRepositoryProvider.overrideWithValue(MockAuthRepository(store, delay: Duration.zero)),
    ]);
    await c.read(sessionProvider.notifier).signInWithApple();
    await c.read(sessionProvider.notifier).completeOnboarding(UserProfile(
          displayName: 'Perf',
          username: 'perf',
          interests: const ['Books'],
          termsAcceptedAt: DateTime.utc(2026, 12, 8),
        ));
    await t.pumpWidget(UncontrolledProviderScope(container: c, child: const QualiaApp()));
    await t.pump(const Duration(seconds: 3));
    final router = c.read(routerProvider);

    Future<void> scrollPage(String name) async {
      final list = find.byType(Scrollable).first;
      await binding.traceAction(() async {
        for (var i = 0; i < 3; i++) {
          await t.fling(list, const Offset(0, -500), 1500);
          await t.pump(const Duration(milliseconds: 900));
          await t.fling(list, const Offset(0, 500), 1500);
          await t.pump(const Duration(milliseconds: 900));
        }
      }, reportKey: name);
    }

    Future<void> idleDrift(String name) => binding.traceAction(
          () => t.pump(const Duration(seconds: 5)),
          reportKey: name,
        );

    await idleDrift('home_drift');
    await scrollPage('home_scroll');

    router.go('/meditate');
    await t.pump(const Duration(seconds: 2));
    await idleDrift('meditate_drift');
    await scrollPage('meditate_scroll');

    router.push('/sounds');
    await t.pump(const Duration(seconds: 2));
    await idleDrift('sounds_drift');

    router.go('/podcast');
    await t.pump(const Duration(seconds: 2));
    await scrollPage('podcast_scroll');
  });
}
