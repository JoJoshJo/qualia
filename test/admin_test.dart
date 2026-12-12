import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/admin/data/admin_media.dart';
import 'package:qualia/features/admin/data/admin_providers.dart';
import 'package:qualia/features/admin/data/admin_state.dart';
import 'package:qualia/features/admin/data/moderation_repository.dart';
import 'package:qualia/features/admin/data/roles.dart';
import 'package:qualia/features/admin/state/admin_controller.dart';
import 'package:qualia/features/audio/data/audio_post.dart';
import 'package:qualia/features/audio/data/audio_repository.dart';
import 'package:qualia/features/auth/data/session.dart';
import 'package:qualia/features/book_club/data/book_club_models.dart';
import 'package:qualia/features/book_club/data/book_club_repository.dart';
import 'package:qualia/features/book_club/data/club_admin_repository.dart';
import 'package:qualia/features/book_club/state/club_local.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/features/settings/state/account.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:qualia/mock/mock_book_club.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;

final now = DateTime(2026, 12, 11, 9);

const me = ClubMember(id: 'u-j', name: 'J Lawson');

Book book(String id) => Book(id: id, title: 'Book $id', author: 'Author $id', description: '', whereToGet: '', coverStyle: 0);

AudioPost draft({String id = 'a-new', String title = 'Morning sit'}) => AudioPost(
      id: id,
      title: title,
      description: 'Ten minutes.',
      category: AudioCategory.meditation,
      coverAsset: null,
      durationSec: 600,
      publishedAt: now,
      audioAsset: '/docs/admin/morning.m4a',
      isDraft: true,
    );

const serverKeys = [MockAudioRepository.key, MockClubAdminRepository.key, MockModerationRepository.key];

Future<Moderation> mod(ProviderContainer c) => c.read(moderationProvider.future);
Future<ClubAdmin> club(ProviderContainer c) => c.read(clubAdminProvider.future);

void main() {
  late SharedPreferences prefs;
  var role = UserRole.admin;
  var clock = now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    role = UserRole.admin;
    clock = now;
  });

  ProviderContainer container({ClubMember who = me}) {
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => clock),
      currentRoleProvider.overrideWith((_) => role),
      clubMeProvider.overrideWithValue(who),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  group('role checks', () {
    test('a member can\'t run admin or moderator actions, even called directly', () async {
      role = UserRole.user;
      final c = container();
      final a = c.read(adminProvider.notifier);
      final before = {for (final k in serverKeys) k: prefs.getString(k)};
      final calls = <String, Future<void> Function()>{
        'saveAudio': () => a.saveAudio(draft(), publish: true),
        'unpublishAudio': () => a.unpublishAudio(mockAudioPosts.first.id),
        'deleteAudio': () => a.deleteAudio(mockAudioPosts.first.id),
        'createThread': () => a.createThread(title: 'Hi', body: 'There'),
        'setPinned': () => a.setPinned('t-week-2', true),
        'setLocked': () => a.setLocked('t-open', true),
        'deleteThread': () => a.deleteThread('t-week-2'),
        'setMonth': () => a.setMonth(book('x'), ['1–4']),
        'openVote': () => a.openVote([book('1'), book('2'), book('3')], now.add(const Duration(days: 3))),
        'closeVote': a.closeVote,
        'pickWinner': a.pickWinner,
        'setRecStatus': () => a.setRecStatus('rec-maya', RecStatus.used),
        'removePost': () => a.removePost('o4'),
        'dismissReport': () => a.dismissReport('rep-1'),
        'suspend': () => a.suspend('u-leo', days: 7),
        'unsuspend': () => a.unsuspend('u-leo'),
        'setRole': () => a.setRole('u-leo', UserRole.admin),
      };
      for (final e in calls.entries) {
        await expectLater(e.value(), throwsA(isA<AdminDenied>()), reason: e.key);
      }
      expect({for (final k in serverKeys) k: prefs.getString(k)}, before, reason: 'nothing changed');
      expect((await mod(c)).log, isEmpty);
    });

    test('moderators moderate but can\'t run admin actions', () async {
      role = UserRole.moderator;
      final a = container().read(adminProvider.notifier);
      await a.removePost('o4');
      await a.dismissReport('rep-1');
      await a.suspend('u-leo', days: 7);
      await expectLater(a.saveAudio(draft(), publish: true), throwsA(isA<AdminDenied>()));
      await expectLater(a.createThread(title: 'Hi', body: 'There'), throwsA(isA<AdminDenied>()));
      await expectLater(a.openVote([book('1'), book('2'), book('3')], now.add(const Duration(days: 1))),
          throwsA(isA<AdminDenied>()));
      await expectLater(a.setRole('u-leo', UserRole.moderator), throwsA(isA<AdminDenied>()));
      await expectLater(a.suspend('u-stan'), throwsA(isA<AdminDenied>()), reason: 'Stan is an admin');
    });

    test('admins change roles, not their own', () async {
      final c = container();
      final a = c.read(adminProvider.notifier);
      await a.setRole('u-maya', UserRole.moderator);
      expect(await a.roleOf('u-maya'), UserRole.moderator);
      expect((await c.read(membersProvider.future)).firstWhere((m) => m.member.id == 'u-maya').role, UserRole.moderator);
      await expectLater(a.setRole(me.id, UserRole.user), throwsArgumentError);
      expect((await mod(c)).log.first.action, 'set role');
    });
  });

  group('audio', () {
    test('draft stays hidden; publish shows it in Stan\'s audio at once, newest first', () async {
      final c = container();
      final a = c.read(adminProvider.notifier);
      final count = mockAudioPosts.length;

      clock = now.add(const Duration(hours: 1));
      await a.saveAudio(draft(), publish: false);
      var live = await c.read(audioPostsProvider.future);
      expect(live.length, count);
      expect(live.any((p) => p.id == 'a-new'), isFalse);
      expect((await c.read(audioPostProvider('a-new').future))!.isDraft, isTrue, reason: 'admin preview');

      await a.saveAudio(draft(), publish: true);
      live = await c.read(audioPostsProvider.future);
      expect(live.first.id, 'a-new');
      expect(live.first.publishedAt, clock);
      expect(live.length, count + 1);

      // Editing a live post keeps its date.
      clock = clock.add(const Duration(days: 1));
      await a.saveAudio(live.first.copyWith(title: 'Morning sit, longer'), publish: true);
      live = await c.read(audioPostsProvider.future);
      expect(live.first.title, 'Morning sit, longer');
      expect(live.first.publishedAt, now.add(const Duration(hours: 1)));

      await a.unpublishAudio('a-new');
      expect((await c.read(audioPostsProvider.future)).any((p) => p.id == 'a-new'), isFalse);

      await a.deleteAudio('a-new');
      expect((await c.read(audioLibraryProvider.future)).any((p) => p.id == 'a-new'), isFalse);

      expect((await mod(c)).log.map((e) => e.action),
          ['delete audio', 'unpublish audio', 'edit audio', 'publish audio', 'save audio draft']);
    });

    test('needs a title and a file; kept on the phone and after sign out', () async {
      final a = container().read(adminProvider.notifier);
      await expectLater(a.saveAudio(draft(title: '  '), publish: true), throwsArgumentError);
      await expectLater(a.saveAudio(draft().copyWith(durationSec: 0), publish: true), throwsArgumentError);
      await a.saveAudio(draft(), publish: true);
      expect((await container().read(audioLibraryProvider.future)).any((p) => p.id == 'a-new'), isTrue);
      expect(prefs.getString(MockAudioRepository.key), isNotNull);
    });
  });

  group('book club', () {
    test('threads: create, pin, lock, delete', () async {
      final c = container();
      final a = c.read(adminProvider.notifier);
      final t = await a.createThread(title: 'December check-in', body: 'How is everyone?');
      var threads = await c.read(threadsProvider.future);
      expect(threads.first.id, 't-open', reason: 'open discussion stays on top');
      expect(threads.map((x) => x.id), contains(t.id));

      await a.setPinned(t.id, true);
      threads = await c.read(threadsProvider.future);
      expect(threads[1].id, t.id);
      expect(threads[1].isPinned, isTrue);

      await a.setLocked(t.id, true);
      expect((await c.read(threadProvider(t.id).future))!.canPost, isFalse);

      await a.deleteThread(t.id);
      expect((await c.read(threadsProvider.future)).any((x) => x.id == t.id), isFalse);
      await expectLater(a.deleteThread('t-open'), throwsArgumentError);
    });

    test('this month\'s book with weekly threads', () async {
      final c = container();
      await c.read(adminProvider.notifier).setMonth(book('jan'), ['1–5', '6–10', '11–15'], weekThreads: true);
      final month = await c.read(clubMonthProvider.future);
      expect(month.book.title, 'Book jan');
      expect(month.weeks.length, 3);
      final weeks = [for (final t in await c.read(threadsProvider.future)) if (t.title.startsWith('Week ')) t.title];
      expect(weeks.take(3), ['Week 1: chapters 1–5', 'Week 2: chapters 6–10', 'Week 3: chapters 11–15']);
    });

    test('vote: open, close early, pick the winner as next month\'s book', () async {
      final c = container();
      final a = c.read(adminProvider.notifier);
      await expectLater(a.openVote([book('1'), book('2')], now.add(const Duration(days: 3))), throwsArgumentError);
      await expectLater(
          a.openVote([book('1'), book('2'), book('3')], now.subtract(const Duration(hours: 1))), throwsArgumentError);

      final poll = await a.openVote(
          [book('1'), book('rec:rec-tom'), book('3')], now.add(const Duration(days: 3)));
      expect((await club(c)).recStatus['rec-tom'], RecStatus.shortlisted);
      final open = (await c.read(activePollProvider.future))!;
      expect(open.id, poll.id);
      expect(open.votes.values.every((v) => v == 0), isTrue);

      await expectLater(a.pickWinner(), throwsStateError, reason: 'still open');
      expect(await c.read(clubLocalProvider.notifier).vote(open, 'rec:rec-tom'), isTrue);

      clock = now.add(const Duration(hours: 2));
      await a.closeVote();
      final closed = (await c.read(activePollProvider.future))!;
      expect(closed.closesAt, clock);
      expect(await c.read(clubLocalProvider.notifier).vote(closed, '1'), isFalse, reason: 'closed');
      await expectLater(a.closeVote(), throwsStateError);

      final winner = await a.pickWinner();
      expect(winner.id, 'rec:rec-tom', reason: 'my vote is the only one');
      expect((await club(c)).nextBook!.id, 'rec:rec-tom');
      expect((await club(c)).recStatus['rec-tom'], RecStatus.used);
      expect((await mod(c)).log.take(3).map((e) => e.action), ['pick winner', 'close vote', 'open vote']);
    });

    test('closing the existing mock vote early', () async {
      final c = container();
      final before = (await c.read(activePollProvider.future))!;
      await c.read(adminProvider.notifier).closeVote();
      final after = (await c.read(activePollProvider.future))!;
      expect(after.id, before.id);
      expect(after.closesAt, now);
      expect((await c.read(adminProvider.notifier).pickWinner()).id, mockBooks[2].id, reason: '24 votes');
    });
  });

  group('moderation', () {
    test('reports: newest first, remove post, dismiss, suspend; each logged', () async {
      role = UserRole.moderator;
      final c = container();
      final a = c.read(adminProvider.notifier);
      expect((await c.read(reportQueueProvider.future)).map((r) => r.report.id), ['rep-1', 'rep-2', 'rep-3']);
      expect(c.read(openReportCountProvider), 3);

      await a.removePost('o4', reportId: 'rep-1');
      await a.dismissReport('rep-3');
      await a.suspend('u-leo', days: 7, reportId: 'rep-2');

      expect({for (final r in await c.read(reportQueueProvider.future)) r.report.id: r.status}, {
        'rep-1': ReportStatus.actioned,
        'rep-2': ReportStatus.actioned,
        'rep-3': ReportStatus.dismissed,
      });
      expect(c.read(openReportCountProvider), 0);

      final log = (await mod(c)).log;
      expect(log.map((e) => '${e.action} ${e.targetType} ${e.targetId}'),
          ['suspend member profile u-leo', 'dismiss report report rep-3', 'remove post post o4']);
      expect(log.every((e) => e.actorId == me.id && e.at == now), isTrue);
      expect(log.first.note, '7 days');

      // The removed post is a placeholder in its thread.
      final posts = await c.read(threadPostsProvider('t-open').future);
      expect(posts.any((p) => p.id == 'o4'), isTrue);
      final shown = await waitFor(c, 't-open');
      final o4 = shown.where((p) => p.id == 'o4');
      expect(o4.isEmpty || (o4.single.removed && o4.single.body.isEmpty), isTrue);
    });

    test('my own reports join the queue', () async {
      final c = container();
      clock = now.add(const Duration(minutes: 5));
      await c.read(clubLocalProvider.notifier).report(ReportTarget.post, 'o2', ReportReason.spam, 'ad');
      expect((await c.read(reportQueueProvider.future)).first.report.reporter.id, me.id);
      expect(c.read(openReportCountProvider), 4);
    });

    test('a suspended member can\'t post until it ends; unsuspend restores it', () async {
      Future<String?> suspensionOfLeo() async {
        final c = container(who: mockLeo);
        await c.read(moderationProvider.future);
        return c.read(mySuspensionProvider);
      }

      final a = container().read(adminProvider.notifier);
      await a.suspend('u-leo', days: 7);
      await expectLater(a.suspend(me.id), throwsArgumentError, reason: 'not yourself');

      final leo = container(who: mockLeo);
      final thread = mockThreads.firstWhere((t) => t.id == 't-open');
      final error = await leo.read(clubLocalProvider.notifier).post(thread, 'Hello again');
      expect(error, contains('can\'t post'));
      expect(leo.read(clubLocalProvider).myPosts, isEmpty);
      expect(leo.read(mySuspensionProvider), isNotNull);

      clock = now.add(const Duration(days: 8));
      final later = container(who: mockLeo);
      expect(await later.read(clubLocalProvider.notifier).post(thread, 'Hello again'), isNull);

      clock = now;
      await container().read(adminProvider.notifier).suspend('u-leo');
      expect(await suspensionOfLeo(), isNotNull, reason: 'permanent');
      await container().read(adminProvider.notifier).unsuspend('u-leo');
      expect(await suspensionOfLeo(), isNull);
    });
  });

  group('screens', () {
    Future<ProviderContainer> app(WidgetTester t, {AdminMedia? media}) async {
      await pumpSignedInApp(t, overrides: [
        clockProvider.overrideWithValue(() => now),
        if (media != null) adminMediaProvider.overrideWithValue(media),
      ]);
      return ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    }

    Future<void> setRole(ProviderContainer c, WidgetTester t, UserRole r) async {
      await t.runAsync(() async {
        final s = c.read(sessionProvider);
        await c.read(sessionProvider.notifier).updateProfile(s.profile!.copyWith(role: r));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    testWidgets('dev switch: tap the version 7 times to become admin; Admin row appears', (t) async {
      final c = await app(t);
      c.read(routerProvider).go(Routes.profile);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-admin')), findsNothing);

      final version = find.text('Version 1.0.0 (1)');
      await t.scrollUntilVisible(version, 300, scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      for (var i = 0; i < 7; i++) {
        await t.tap(version);
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pumpAndSettle();
      expect(find.text('Developer: test role'), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.text('Admin'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pumpAndSettle();
      expect(c.read(currentRoleProvider), UserRole.admin);

      await t.scrollUntilVisible(find.byKey(const ValueKey('profile-admin')), -300,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-admin')), findsOneWidget);
    });

    testWidgets('hub: admins see everything, moderators only moderation; members are turned away', (t) async {
      final c = await app(t);
      c.read(routerProvider).push(Routes.admin);
      await t.pumpAndSettle();
      expect(find.textContaining('only for moderators'), findsOneWidget);

      await setRole(c, t, UserRole.moderator);
      expect(find.byKey(const ValueKey('admin-reports')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-audio')), findsNothing);
      expect(find.text('3 open'), findsOneWidget);

      await setRole(c, t, UserRole.admin);
      expect(find.byKey(const ValueKey('admin-audio')), findsOneWidget);
      await t.runAsync(() => c.read(adminStatsProvider.future));
      await t.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'Open reports: 3'), findsOneWidget);
    });

    testWidgets('reports: hours since reported, amber after 12 h; remove from the queue', (t) async {
      final c = await app(t);
      await setRole(c, t, UserRole.moderator);
      c.read(routerProvider).push(Routes.adminReports);
      await t.pumpAndSettle();
      Color colorOf(String id) => t.widget<Text>(find.byKey(ValueKey('age-$id'))).style!.color!;
      expect(find.text('3 h of 24 h'), findsOneWidget);
      expect(find.text('14 h of 24 h'), findsOneWidget);
      expect(colorOf('rep-2'), isNot(colorOf('rep-1')));
      expect(colorOf('rep-2'), colorOf('rep-3'));
      expect(find.text('In Open discussion'), findsWidgets, reason: 'post shown in context');

      await t.tap(find.text('Remove post').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(find.text('3 h of 24 h'), findsNothing);
      expect((await t.runAsync(() => c.read(moderationProvider.future)))!.log.first.action, 'remove post');
    });

    testWidgets('new audio: pick a file, length read from it, publish shows it on Home data', (t) async {
      final c = await app(t, media: _FakeMedia());
      await setRole(c, t, UserRole.admin);
      c.read(routerProvider).push(Routes.adminAudioEdit);
      await t.pumpAndSettle();
      await t.tap(find.text('Pick audio file'));
      await t.pumpAndSettle();
      expect(find.textContaining('Evening wind-down.m4a'), findsOneWidget);
      expect(find.textContaining('12:34'), findsOneWidget);
      expect(find.text('Play preview'), findsOneWidget);
      await t.tap(find.text('Publish'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      final live = c.read(audioPostsProvider).value!;
      expect(live.first.title, 'Evening wind-down');
      expect(live.first.durationSec, 754);
      expect(live.first.coverAsset, isNull, reason: 'gold blob');
    });

    testWidgets('long-press a post: moderators get "Remove (moderator)"', (t) async {
      final c = await app(t);
      final thread = mockThreads.firstWhere((x) => x.id == 't-open');
      c.read(routerProvider).push(Routes.thread(thread.id), extra: thread);
      await t.pumpAndSettle();
      final post = find.text(mockThreadPosts.firstWhere((p) => p.id == 'o2').body);
      await t.longPress(post);
      await t.pumpAndSettle();
      expect(find.text('Remove (moderator)'), findsNothing);
      await t.tapAt(const Offset(20, 100));
      await t.pumpAndSettle();

      await setRole(c, t, UserRole.moderator);
      await t.longPress(post);
      await t.pumpAndSettle();
      await t.tap(find.text('Remove (moderator)'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(find.text('Removed by a moderator'), findsOneWidget);
    });

    testWidgets('sign out keeps the admin store (it stands in for the server)', (t) async {
      final c = await app(t);
      await setRole(c, t, UserRole.admin);
      await t.runAsync(() => c.read(adminProvider.notifier).removePost('o4'));
      await t.runAsync(() => c.read(accountActionsProvider).signOut());
      await t.pump(const Duration(milliseconds: 600));
      expect(c.read(sharedPreferencesProvider).getString(MockModerationRepository.key), isNotNull);
    });
  });
}

Future<List<ThreadPost>> waitFor(ProviderContainer c, String id) async {
  await c.read(threadPostsProvider(id).future);
  return c.read(threadViewProvider(id)).value!;
}

class _FakeMedia implements AdminMedia {
  @override
  Future<PickedAudio?> pickAudio() async =>
      const PickedAudio(path: '/docs/admin/evening.m4a', name: 'Evening wind-down.m4a', durationSec: 754);

  @override
  Future<String?> pickImage() async => null;
}
