import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/motion/motion.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/core/theme/theme_mode_controller.dart';
import 'package:qualia/features/auth/data/session.dart';
import 'package:qualia/features/book_club/state/club_local.dart';
import 'package:qualia/features/breathing/data/practice_log.dart';
import 'package:qualia/features/journal/state/journal_controller.dart';
import 'package:qualia/features/plan/data/plan_reminders.dart';
import 'package:qualia/features/saved/saved_controller.dart';
import 'package:qualia/features/settings/state/account.dart';
import 'package:qualia/features/settings/state/settings.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:qualia/mock/mock_book_club.dart';
import 'package:qualia/mock/mock_podcast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;
import 'plan_test.dart' show FakeReminders;

final now = DateTime(2026, 12, 11, 9);

void main() {
  group('saved', () {
    test('save, unsave, newest first, kept on the phone', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var clock = now;
      ProviderContainer container() {
        final c = ProviderContainer(overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => clock),
        ]);
        addTearDown(c.dispose);
        return c;
      }

      final c = container();
      final saved = c.read(savedProvider.notifier);
      expect(await saved.toggle(SavedKind.episode, 'e1'), isTrue);
      clock = clock.add(const Duration(minutes: 1));
      expect(await saved.toggle(SavedKind.audio, 'a1'), isTrue);
      expect(saved.isSaved(SavedKind.episode, 'e1'), isTrue);
      expect(saved.isSaved(SavedKind.audio, 'e1'), isFalse, reason: 'kind matters');
      expect(container().read(savedProvider).map((s) => s.id), ['a1', 'e1']);
      expect(await saved.toggle(SavedKind.episode, 'e1'), isFalse);
      expect(container().read(savedProvider).map((s) => s.id), ['a1']);
    });
  });

  group('screens', () {
    Future<ProviderContainer> app(WidgetTester t, {Map<String, Object> prefs = const {}, FakeReminders? reminders}) async {
      await pumpSignedInApp(t, prefs: prefs, overrides: [
        clockProvider.overrideWithValue(() => now),
        if (reminders != null) planRemindersProvider.overrideWithValue(reminders),
      ]);
      return ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    }

    Future<void> settle(WidgetTester t) async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }

    /// Scrolls Profile until [text] is mid-screen (clear of the nav bar).
    Future<void> show(WidgetTester t, String text) async {
      await t.scrollUntilVisible(find.text(text), 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(t.element(find.text(text)), alignment: 0.5);
      await t.pump();
    }

    testWidgets('save from an episode and an audio page; listed under Profile → Saved', (t) async {
      final c = await app(t);
      final episode = mockEpisodes.first;
      final post = mockAudioPosts.first;
      c.read(routerProvider).push('/episode/${episode.id}');
      await settle(t);
      await t.tap(find.text('Save'));
      await settle(t);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Saved to your profile.'), findsOneWidget);
      c.read(routerProvider).pop();
      await settle(t);
      c.read(routerProvider).push('/audio/${post.id}');
      await settle(t);
      await t.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text('Save'));
      await settle(t);
      c.read(routerProvider).pop();
      await settle(t);

      c.read(routerProvider).push('/saved');
      await settle(t);
      expect(find.text('Episodes'), findsOneWidget);
      expect(find.text(episode.title), findsOneWidget);
      expect(find.text('Stan\'s audio'), findsOneWidget);
      expect(find.text(post.title), findsOneWidget);
    });

    testWidgets('saved: empty state', (t) async {
      final c = await app(t);
      c.read(routerProvider).push('/saved');
      await settle(t);
      expect(find.textContaining('Nothing saved yet'), findsOneWidget);
    });

    testWidgets('edit profile: name, username, interests; checks and saves', (t) async {
      final c = await app(t);
      c.read(routerProvider).go('/profile');
      await settle(t);
      await t.tap(find.text('Edit profile'));
      await settle(t);

      await t.enterText(find.widgetWithText(TextFormField, 'Name'), 'Josh L');
      await t.enterText(find.widgetWithText(TextFormField, 'Username'), 'jo');
      await t.pump();
      expect(find.text('At least 3 characters'), findsOneWidget);
      await t.tap(find.text('Save'));
      await settle(t);
      expect(c.read(sessionProvider).profile!.displayName, 'J Lawson', reason: 'not saved while invalid');

      await t.enterText(find.widgetWithText(TextFormField, 'Username'), 'joshl');
      // Down to two interests: needs one more.
      await t.tap(find.text('Art'));
      await t.pump();
      expect(find.text('Pick at least 3. 1 more to go.'), findsOneWidget);
      await t.tap(find.text('Save'));
      await settle(t);
      expect(c.read(sessionProvider).profile!.displayName, 'J Lawson');

      await t.tap(find.text('Meditation'));
      await t.pump();
      await t.tap(find.text('Save'));
      await settle(t);
      final p = c.read(sessionProvider).profile!;
      expect((p.displayName, p.username), ('Josh L', 'joshl'));
      expect(p.interests, ['Meditation', 'Nature', 'Books']);
      expect(find.text('@joshl'), findsOneWidget, reason: 'back on Profile');
    });

    testWidgets('reduce motion setting turns it on across the app', (t) async {
      final c = await app(t);
      c.read(routerProvider).go('/profile');
      await settle(t);
      await show(t, 'Phone setting');
      expect(Motion.reduced(t.element(find.text('Reduce motion'))), isFalse);
      await t.tap(find.text('On'));
      await settle(t);
      expect(Motion.reduced(t.element(find.text('Reduce motion'))), isTrue);
      expect(c.read(sharedPreferencesProvider).getBool(MotionSettingController.key), isTrue);
      await t.tap(find.text('Phone setting'));
      await settle(t);
      expect(Motion.reduced(t.element(find.text('Reduce motion'))), isFalse);
    });

    testWidgets('notifications: make a plan first, then the reminder card', (t) async {
      final c = await app(t);
      c.read(routerProvider).push('/notifications');
      await settle(t);
      expect(find.text('Make my plan'), findsOneWidget);
      expect(find.text('Daily reminder'), findsOneWidget);
    });

    testWidgets('about: terms, privacy, rules, contact', (t) async {
      final c = await app(t);
      for (final (doc, text) in [
        ('terms', 'Terms of Use'),
        ('privacy', 'Your journal is private. It is never shown to anyone else.'),
        ('rules', 'Mark spoilers.'),
        ('contact', 'Contact'),
      ]) {
        c.read(routerProvider).push('/about/$doc');
        await settle(t);
        expect(find.text(text), findsOneWidget, reason: doc);
        c.read(routerProvider).pop();
        await settle(t);
      }
    });

    Future<ProviderContainer> withData(WidgetTester t, FakeReminders reminders) async {
      final c = await app(t, prefs: {ThemeModeController.prefsKey: 'dark'}, reminders: reminders);
      await t.runAsync(() async {
        final j = c.read(journalProvider.notifier);
        await j.save(j.draft().copyWith(body: 'Secret thought'));
        await c.read(savedProvider.notifier).toggle(SavedKind.episode, 'e1');
        await c.read(clubLocalProvider.notifier).block(mockTom);
        await c.read(practiceLogProvider).add(
            PracticeSession(type: 'breathing', pattern: 'box', seconds: 120, date: now));
      });
      c.read(routerProvider).go('/profile');
      await settle(t);
      return c;
    }

    void expectWiped(ProviderContainer c, FakeReminders reminders) {
      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getKeys(), {ThemeModeController.prefsKey}, reason: 'only phone settings stay');
      expect(c.read(sessionProvider).signedIn, isFalse);
      expect(c.read(journalProvider), isEmpty);
      expect(c.read(savedProvider), isEmpty);
      expect(c.read(clubLocalProvider).blocked, isEmpty);
      expect(c.read(practiceSessionsProvider), isEmpty);
      expect(reminders.scheduled.last, isEmpty, reason: 'reminders cancelled');
    }

    testWidgets('sign out removes the person\'s data from the phone', (t) async {
      final reminders = FakeReminders();
      final c = await withData(t, reminders);
      await show(t, 'Sign out');
      await t.tap(find.text('Sign out'));
      await settle(t);
      expect(find.textContaining('removes your profile, journal'), findsOneWidget);
      await t.tap(find.text('Sign out').last);
      await settle(t);
      expectWiped(c, reminders);
      expect(find.text('Secret thought'), findsNothing);
    });

    testWidgets('delete account asks twice; Cancel keeps everything', (t) async {
      final reminders = FakeReminders();
      final c = await withData(t, reminders);
      await show(t, 'Delete account');
      await t.tap(find.text('Delete account'));
      await settle(t);
      expect(find.text('Delete your account?'), findsOneWidget);
      await t.tap(find.text('Continue'));
      await settle(t);
      expect(find.text('This can\'t be undone.'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(c.read(sessionProvider).signedIn, isTrue);
      expect(c.read(journalProvider), hasLength(1));

      await t.tap(find.text('Delete account'));
      await settle(t);
      await t.tap(find.text('Continue'));
      await settle(t);
      await t.tap(find.text('Delete account').last);
      await settle(t);
      expectWiped(c, reminders);
    });

    testWidgets('the next person to sign in sees none of it', (t) async {
      final reminders = FakeReminders();
      final c = await withData(t, reminders);
      await t.runAsync(() => c.read(accountActionsProvider).signOut());
      await t.runAsync(() => c.read(sessionProvider.notifier).signInWithGoogle());
      expect(c.read(journalProvider), isEmpty);
      expect(c.read(clubLocalProvider).blocked, isEmpty);
    });
  });
}
