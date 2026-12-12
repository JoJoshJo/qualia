import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/core/theme/theme_mode_controller.dart';
import 'package:qualia/features/profile/ui/pull_cord/pull_cord.dart';
import 'package:qualia/features/profile/ui/pull_cord/rope_physics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp, tapTab;

Future<ProviderContainer> _container() async {
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

/// Bulb's resting centre on a 390-wide screen: the cord hangs from
/// 44 px in from the right edge; the bulb centre is 18 px below the cap.
const _bulb = Offset(390 - PullCordLayer.boxWidth / 2, 13.0 * 13 + 18);

/// The switch fires after a short flash, and the 600 ms crossfade starts on
/// the frame after that, so pump past both.
Future<void> _settleTheme(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 200));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _pull(WidgetTester t, double dy) async {
  // Let any swing die down so the touch lands on the bulb.
  for (var i = 0; i < 400; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
  final g = await t.startGesture(_bulb);
  for (var i = 1; i <= 10; i++) {
    await g.moveTo(_bulb + Offset(0, dy * i / 10));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await _settleTheme(t);
}

void main() {
  group('theme setting', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('defaults to System', () async {
      final c = await _container();
      expect(c.read(themeModeProvider), ThemeMode.system);
    });

    test('is saved on the phone and survives a relaunch', () async {
      final first = await _container();
      await first.read(themeModeProvider.notifier).set(ThemeMode.light);
      expect(first.read(themeModeProvider), ThemeMode.light);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeModeController.prefsKey), 'light');

      // "Relaunch": a fresh container reading the same storage.
      final second = await _container();
      expect(second.read(themeModeProvider), ThemeMode.light);

      await second.read(themeModeProvider.notifier).set(ThemeMode.system);
      final third = await _container();
      expect(third.read(themeModeProvider), ThemeMode.system);
    });

    test('toggle leaves System and picks the opposite of what is showing', () async {
      final c = await _container();
      await c.read(themeModeProvider.notifier).toggle(Brightness.dark);
      expect(c.read(themeModeProvider), ThemeMode.light);
      await c.read(themeModeProvider.notifier).toggle(Brightness.light);
      expect(c.read(themeModeProvider), ThemeMode.dark);
    });

    test('effective brightness', () {
      expect(effectiveBrightness(ThemeMode.system, Brightness.light), Brightness.light);
      expect(effectiveBrightness(ThemeMode.system, Brightness.dark), Brightness.dark);
      expect(effectiveBrightness(ThemeMode.dark, Brightness.light), Brightness.dark);
      expect(effectiveBrightness(ThemeMode.light, Brightness.dark), Brightness.light);
    });
  });

  group('pull cord threshold', () {
    RopePhysics settledRope() {
      final r = RopePhysics(anchor: const Offset(44, 0));
      for (var i = 0; i < 300; i++) {
        r.step();
      }
      return r;
    }

    test('toggles only past 38 px', () {
      expect(RopePhysics.shouldToggle(0), isFalse);
      expect(RopePhysics.shouldToggle(38), isFalse);
      expect(RopePhysics.shouldToggle(38.5), isTrue);
    });

    test('a short pull springs back, a long one toggles', () {
      final r = settledRope();
      final start = r.bulb;
      r
        ..startDrag(start)
        ..dragTo(start + const Offset(0, 30));
      expect(r.release(), isFalse);

      r
        ..startDrag(r.bulb)
        ..dragTo(r.bulb + const Offset(0, 45));
      expect(r.release(), isTrue);
    });

    test('the max pull counts, even if the finger comes back up', () {
      final r = settledRope();
      final start = r.bulb;
      r
        ..startDrag(start)
        ..dragTo(start + const Offset(0, 50))
        ..dragTo(start);
      expect(r.release(), isTrue);
    });

    test('drag is clamped to -10..+60 px and x is damped by half', () {
      final r = settledRope();
      final start = r.bulb;
      r
        ..startDrag(start)
        ..dragTo(start + const Offset(40, 500))
        ..step();
      expect(r.maxPull, 60);
      expect(r.bulb.dy, r.restY + 60);
      expect(r.bulb.dx, closeTo(44 + (start.dx + 40 - 44) * 0.5, 0.001));

      r
        ..dragTo(start + const Offset(0, -500))
        ..step();
      expect(r.bulb.dy, r.restY - 10);
      r.release();
    });

    test('a released rope settles back to rest', () {
      final r = settledRope()..kick(9);
      expect(r.settled, isFalse);
      for (var i = 0; i < 1200; i++) {
        r.step();
      }
      expect(r.settled, isTrue);
      expect(r.bulb.dx, closeTo(44, 0.5));
    });
  });

  group('pull cord on Profile', () {
    testWidgets('short pull keeps the mode, long pull switches and saves it', (t) async {
      await pumpSignedInApp(t, prefs: {ThemeModeController.prefsKey: 'dark'});
      await tapTab(t, 'Profile');
      final prefs = await SharedPreferences.getInstance();

      expect(find.text('Pull the light'), findsOneWidget);
      expect(find.bySemanticsLabel('Switch to light mode'), findsOneWidget);

      await _pull(t, 25);
      expect(prefs.getString(ThemeModeController.prefsKey), 'dark');
      expect(Theme.of(t.element(find.text('Settings'))).brightness, Brightness.dark);

      await _pull(t, 55);
      expect(prefs.getString(ThemeModeController.prefsKey), 'light');
      expect(Theme.of(t.element(find.text('Settings'))).brightness, Brightness.light);
      expect(find.bySemanticsLabel('Switch to dark mode'), findsOneWidget);
      expect(prefs.getBool(PullCordLayer.hintSeenKey), isTrue);

      await _pull(t, 55);
      expect(prefs.getString(ThemeModeController.prefsKey), 'dark');
    });

    testWidgets('Settings: System / Dark / Light', (t) async {
      await pumpSignedInApp(t);
      await tapTab(t, 'Profile');
      final prefs = await SharedPreferences.getInstance();

      // Mid-screen, clear of the nav bar.
      await Scrollable.ensureVisible(t.element(find.text('Dark')), alignment: 0.5);
      await t.pump();
      await t.tap(find.text('Dark'));
      await _settleTheme(t);
      expect(prefs.getString(ThemeModeController.prefsKey), 'dark');
      expect(Theme.of(t.element(find.text('Settings'))).brightness, Brightness.dark);

      await t.tap(find.text('Light'));
      await _settleTheme(t);
      expect(Theme.of(t.element(find.text('Settings'))).brightness, Brightness.light);

      await t.tap(find.text('System'));
      await _settleTheme(t);
      expect(prefs.getString(ThemeModeController.prefsKey), 'system');
    });

    testWidgets('reduce motion: a tap on the bulb toggles', (t) async {
      await pumpSignedInApp(t, reduceMotion: true, prefs: {ThemeModeController.prefsKey: 'light'});
      await tapTab(t, 'Profile');
      final prefs = await SharedPreferences.getInstance();

      await t.tapAt(_bulb);
      await _settleTheme(t);
      expect(prefs.getString(ThemeModeController.prefsKey), 'dark');
    });

    testWidgets('first-visit hint stays hidden once seen', (t) async {
      await pumpSignedInApp(t, prefs: {PullCordLayer.hintSeenKey: true});
      await tapTab(t, 'Profile');
      final hint = t.widget<AnimatedOpacity>(
        find.ancestor(of: find.text('Pull the light'), matching: find.byType(AnimatedOpacity)),
      );
      expect(hint.opacity, 0);
    });
  });
}
