import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/router/app_router.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/book_club/data/book_club_models.dart';
import 'package:qualia/features/book_club/data/book_club_repository.dart';
import 'package:qualia/features/book_club/data/club_rules.dart';
import 'package:qualia/features/book_club/state/club_local.dart';
import 'package:qualia/features/player/state/sleep_timer_controller.dart';
import 'package:qualia/mock/mock_book_club.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;

final now = DateTime(2026, 12, 11, 12);

ClubThread thread(String id) => mockThreads.firstWhere((t) => t.id == id);

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ProviderContainer container({DateTime? at}) {
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => at ?? now),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  Future<List<ThreadPost>> view(ProviderContainer c, String id) async {
    await c.read(threadPostsProvider(id).future);
    return c.read(threadViewProvider(id)).requireValue;
  }

  group('vote rules', () {
    final poll = mockActivePoll(now); // 18 / 24 / 11, closes 28 Dec

    test('one vote per user, added to everyone else\'s', () {
      expect(ClubRules.counts(poll, null), {'b-siddhartha': 18, 'b-the-book': 24, 'b-meditations': 11});
      expect(ClubRules.counts(poll, 'b-meditations')['b-meditations'], 12);
      expect(ClubRules.total(poll, 'b-meditations'), 54);
      expect(ClubRules.percents(poll, null).values.fold(0, (a, b) => a + b), 100);
      expect(ClubRules.percents(poll, 'b-siddhartha').values.fold(0, (a, b) => a + b), 100);
    });

    test('can change the vote until it closes, then not', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      expect(await ctrl.vote(poll, 'b-siddhartha'), isTrue);
      expect(await ctrl.vote(poll, 'b-the-book'), isTrue);
      expect(c.read(clubLocalProvider).votes, {'poll-next': 'b-the-book'}, reason: 'still one vote');
      expect(ClubRules.total(poll, c.read(clubLocalProvider).votes['poll-next']), 54);
      expect(await ctrl.vote(poll, 'b-unknown'), isFalse);

      final late = container(at: poll.closesAt);
      expect(ClubRules.isOpen(poll, poll.closesAt), isFalse);
      expect(ClubRules.isOpen(poll, poll.closesAt.subtract(const Duration(seconds: 1))), isTrue);
      expect(await late.read(clubLocalProvider.notifier).vote(poll, 'b-meditations'), isFalse);
      expect(late.read(clubLocalProvider).votes['poll-next'], 'b-the-book', reason: 'kept, and saved');
    });

    test('winner: most votes; a tie goes to the first listed; my vote counts', () {
      expect(ClubRules.winner(poll, null).id, 'b-the-book');
      final tied = BookPoll(
        id: 'x',
        title: 'x',
        options: poll.options,
        votes: const {'b-siddhartha': 5, 'b-the-book': 6, 'b-meditations': 6},
        closesAt: now,
      );
      expect(ClubRules.winner(tied, null).id, 'b-the-book');
      expect(ClubRules.winner(tied, 'b-meditations').id, 'b-meditations');
    });
  });

  group('posting limits', () {
    test('1–1000 characters, trimmed; counter from 900', () {
      expect(ClubRules.postError(''), isNotNull);
      expect(ClubRules.postError('   \n '), isNotNull);
      expect(ClubRules.postError('a'), isNull);
      expect(ClubRules.postError('a' * 1000), isNull);
      expect(ClubRules.postError('a' * 1001), isNotNull);
      expect(ClubRules.postError('  ${'a' * 1000}  '), isNull, reason: 'spaces trimmed');
      expect(ClubRules.length('📚' * 10), 10, reason: 'emoji count as one');
      expect(ClubRules.showCounter('a' * 899), isFalse);
      expect(ClubRules.showCounter('a' * 900), isTrue);
    });

    test('posts are saved on the phone; locked threads refuse', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      expect(await ctrl.post(thread('t-open'), '   '), isNotNull);
      expect(await ctrl.post(thread('t-open'), 'a' * 1001), isNotNull);
      expect(await ctrl.post(thread('t-welcome'), 'Hello'), 'This thread is locked.');
      expect(await ctrl.post(thread('t-open'), '  Loving this month  ', spoiler: true), isNull);

      final again = container();
      final posts = await view(again, 't-open');
      final mine = posts.where((p) => p.author.id == 'me').single;
      expect(mine.body, 'Loving this month');
      expect(mine.spoiler, isTrue);
      expect(mine.postedAt, now);
      expect(again.read(threadStatsProvider('t-open')).replies, 13);
    });
  });

  group('reply nesting', () {
    test('replies are one level deep, oldest first; replying to a reply joins its post', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      final before = await view(c, 't-week-2');
      final reply = before.firstWhere((p) => p.id == 'w1-r1');
      await ctrl.post(thread('t-week-2'), 'Agree with Daniel', replyTo: reply);

      final nodes = ClubRules.nest(await view(c, 't-week-2'), newestFirst: true);
      expect(nodes.map((n) => n.post.id), ['w3', 'w2', 'w1'], reason: 'newest first');
      final w1 = nodes.last;
      expect(w1.replies.map((r) => r.id).take(2), ['w1-r1', 'w1-r2']);
      expect(w1.replies.last.body, 'Agree with Daniel');
      expect(w1.replies.last.parentId, 'w1');
      expect(ClubRules.nest(await view(c, 't-week-2'), newestFirst: false).map((n) => n.post.id),
          ['w1', 'w2', 'w3']);
    });

    test('collapsed after 2: "Show 5 more replies"', () async {
      final c = container();
      final o1 = ClubRules.nest(await view(c, 't-open'), newestFirst: true).firstWhere((n) => n.post.id == 'o1');
      expect(o1.replies, hasLength(7));
      expect(ClubRules.shownReplies(o1, expanded: false), hasLength(2));
      expect(ClubRules.hiddenReplies(o1, expanded: false), 5);
      expect(ClubRules.shownReplies(o1, expanded: true), hasLength(7));
      expect(ClubRules.hiddenReplies(o1, expanded: true), 0);
    });

    test('a reply whose post is gone is dropped', () {
      final orphan = ThreadPost(
          id: 'x', threadId: 't', author: mockTom, body: 'hi', postedAt: now, parentId: 'missing');
      expect(ClubRules.nest([orphan], newestFirst: true), isEmpty);
    });
  });

  group('blocking', () {
    test('hides that member\'s posts and replies everywhere, at once; undo restores', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      final openBefore = (await view(c, 't-open')).length;
      await ctrl.block(mockMaya);

      for (final id in ['t-open', 't-week-2', 't-welcome']) {
        expect((await view(c, id)).where((p) => p.author.id == mockMaya.id), isEmpty, reason: id);
      }
      // Maya's w1 post is gone, so the replies under it go with it.
      expect((await view(c, 't-week-2')).map((p) => p.id), ['w2', 'w3']);
      expect((await view(c, 't-open')).length, openBefore - 1, reason: 'her reply under o1');
      expect(c.read(threadStatsProvider('t-week-2')).replies, 2);

      expect(container().read(clubLocalProvider).blocked, {mockMaya.id: 'Maya'}, reason: 'saved');
      await ctrl.unblock(mockMaya.id);
      expect((await view(c, 't-week-2')).length, 5);
    });

    test('can\'t block yourself', () async {
      final c = container();
      await c.read(clubLocalProvider.notifier).block(const ClubMember(id: 'me', name: 'You'));
      expect(c.read(clubLocalProvider).blocked, isEmpty);
    });
  });

  group('edit and delete (own posts only)', () {
    test('edit marks "edited"; others\' posts can\'t be edited; delete takes own replies too', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      await ctrl.post(thread('t-open'), 'First thought');
      final mine = (await view(c, 't-open')).firstWhere((p) => p.author.id == 'me');
      await ctrl.post(thread('t-open'), 'And a follow-up', replyTo: mine);

      expect(await ctrl.edit(mine.id, 'Better thought'), isNull);
      expect(await ctrl.edit(mine.id, ''), isNotNull);
      expect(await ctrl.edit('o1', 'Not mine'), isNotNull);
      final edited = (await view(c, 't-open')).firstWhere((p) => p.id == mine.id);
      expect(edited.body, 'Better thought');
      expect(edited.edited, isTrue);

      await ctrl.delete(mine.id);
      expect((await view(c, 't-open')).where((p) => p.author.id == 'me'), isEmpty);
      expect((await view(c, 't-open')).where((p) => p.id == 'o1'), hasLength(1));
    });

    test('likes: one per post, toggles', () async {
      final c = container();
      final ctrl = c.read(clubLocalProvider.notifier);
      int likes() => c.read(threadViewProvider('t-open')).requireValue.firstWhere((p) => p.id == 'o3').likes;
      await view(c, 't-open');
      expect(likes(), 11);
      await ctrl.toggleLike('o3');
      expect(likes(), 12);
      await ctrl.toggleLike('o3');
      expect(likes(), 11);
    });
  });

  group('reports', () {
    test('saved with target, reason and details', () async {
      final c = container();
      await c.read(clubLocalProvider.notifier).report(ReportTarget.post, 'w2', ReportReason.spoilers, '  ch 10 ');
      final r = container().read(clubLocalProvider).reports.single;
      expect((r.target, r.targetId, r.reason, r.details, r.createdAt),
          (ReportTarget.post, 'w2', ReportReason.spoilers, 'ch 10', now));
    });
  });

  group('screens', () {
    Future<ProviderContainer> openThread(WidgetTester t, String id) async {
      await pumpSignedInApp(t, overrides: [clockProvider.overrideWithValue(() => now)]);
      final c = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
      c.read(routerProvider).push('/thread/$id');
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      return c;
    }

    /// Scrolls the thread until [f] is built and on screen.
    Future<void> reveal(WidgetTester t, Finder f) async {
      await t.scrollUntilVisible(f, 200,
          scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
      await t.pump();
    }

    Future<void> settle(WidgetTester t) async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }

    testWidgets('report a post: reason, send, "we review within 24 hours"', (t) async {
      final c = await openThread(t, 't-week-2');
      final post = find.text('Honestly the animal chapters lost me a bit. Anyone want to convince me?');
      await reveal(t, post);
      await t.longPress(post);
      await settle(t);
      await t.tap(find.text('Report post'));
      await settle(t);
      expect(find.text('Report this post'), findsOneWidget);
      for (final r in ReportReason.values) {
        expect(find.text(r.label), findsOneWidget);
      }
      // "Other" needs details before it can be sent.
      await t.tap(find.text('Other'));
      await t.pump();
      await t.tap(find.text('Send report'));
      await t.pump();
      expect(find.text('Report this post'), findsOneWidget, reason: 'not sent yet');
      await t.tap(find.text('Spam'));
      await t.pump();
      await t.tap(find.text('Send report'));
      await settle(t);
      expect(find.text('Thanks. We review reports within 24 hours.'), findsOneWidget);
      expect(c.read(clubLocalProvider).reports.single.targetId, 'w3');
    });

    testWidgets('block from a post hides them at once; Profile lists them to undo', (t) async {
      final c = await openThread(t, 't-week-2');
      await reveal(t, find.textContaining('animal chapters'));
      await t.longPress(find.textContaining('animal chapters'));
      await settle(t);
      await t.tap(find.text('Block Aisha'));
      await settle(t);
      await t.tap(find.text('Block'));
      await settle(t);
      expect(find.textContaining('animal chapters'), findsNothing);
      expect(find.text('Aisha blocked.'), findsOneWidget);

      c.read(routerProvider).push('/blocked-users');
      await settle(t);
      expect(find.text('Aisha'), findsOneWidget);
      await t.tap(find.text('Unblock Aisha'));
      await settle(t);
      expect(find.text('You haven\'t blocked anyone.'), findsOneWidget);
    });

    testWidgets('post, see counter near the limit, then edit and delete my post', (t) async {
      await openThread(t, 't-open');
      expect(find.text('Be kind. Mark spoilers. Rules', findRichText: true), findsOneWidget);
      await t.enterText(find.byType(TextField), 'a' * 950);
      await t.pump();
      expect(find.text('950 / 1000'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Halfway through and loving it');
      await t.pump();
      expect(find.text('950 / 1000'), findsNothing);
      await t.tap(find.bySemanticsLabel('Post'));
      await settle(t);
      await reveal(t, find.text('Halfway through and loving it'));
      expect(find.text('Halfway through and loving it'), findsOneWidget);

      await t.longPress(find.text('Halfway through and loving it'));
      await settle(t);
      await t.tap(find.text('Edit'));
      await settle(t);
      await t.enterText(find.byType(TextField).last, 'Two thirds through and loving it');
      await t.tap(find.text('Save'));
      await settle(t);
      expect(find.text('Two thirds through and loving it'), findsOneWidget);
      expect(find.text('Today · edited'), findsOneWidget);

      await t.longPress(find.text('Two thirds through and loving it'));
      await settle(t);
      await t.tap(find.text('Delete'));
      await settle(t);
      await t.tap(find.text('Delete').last);
      await settle(t);
      expect(find.text('Two thirds through and loving it'), findsNothing);
    });

    testWidgets('spoilers are blurred until tapped; locked threads have no composer', (t) async {
      await openThread(t, 't-week-2');
      await reveal(t, find.text('Spoiler · tap to show'));
      expect(find.text('Spoiler · tap to show'), findsOneWidget);
      await t.tap(find.text('Spoiler · tap to show'));
      await t.pump();
      expect(find.text('Spoiler · tap to show'), findsNothing);

      final c = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
      c.read(routerProvider).push('/thread/t-welcome');
      await settle(t);
      expect(find.text('This thread is locked'), findsOneWidget);
      expect(find.text('Add to the discussion…'), findsNothing);
    });
  });
}
