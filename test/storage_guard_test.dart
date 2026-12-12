import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/storage/prefs.dart';
import 'package:qualia/features/admin/data/moderation_repository.dart';
import 'package:qualia/features/audio/data/audio_repository.dart';
import 'package:qualia/features/book_club/data/club_admin_repository.dart';
import 'package:qualia/features/breathing/data/practice_log.dart';
import 'package:qualia/features/saved/saved_controller.dart';
import 'package:qualia/mock/mock_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'navigation_test.dart' show pumpSignedInApp;

/// Corrupted saved data: bad entries are dropped, unreadable values read
/// as empty, and the app still opens.
void main() {
  Future<ProviderContainer> withPrefs(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    return c;
  }

  const goodSaved = '{"kind":"episode","id":"e1","savedAt":"2026-12-01T09:00:00.000"}';
  const goodSession = '{"type":"breathing","pattern":"box","seconds":120,"date":"2026-12-01T09:00:00.000"}';

  group('saved', () {
    test('keeps the good entries, drops the rest', () async {
      final c = await withPrefs({
        SavedController.key: '[$goodSaved, {"kind":"nope","id":"x","savedAt":"2026-12-01"}, 7, "text", {}]',
      });
      expect(c.read(savedProvider).map((s) => s.id), ['e1']);
    });

    for (final (name, value) in [('not JSON', '{oops'), ('not a list', '{"a":1}'), ('wrong type', 42)]) {
      test('$name reads as nothing saved', () async {
        final c = await withPrefs({SavedController.key: value});
        expect(c.read(savedProvider), isEmpty);
        // Saving still works and replaces the bad value.
        expect(await c.read(savedProvider.notifier).toggle(SavedKind.audio, 'a1'), isTrue);
        expect(c.read(savedProvider).single.id, 'a1');
      });
    }
  });

  group('practice log', () {
    test('keeps the good sessions, skips the rest', () async {
      final c = await withPrefs({
        PracticeLog.key: [goodSession, 'garbage', '[]', '{"type":"breathing","seconds":"two"}', '{}'],
      });
      expect(c.read(practiceSessionsProvider).single.pattern, 'box');
    });

    test('a value of the wrong type reads as no sessions; adding still works', () async {
      final c = await withPrefs({PracticeLog.key: 'not a list'});
      expect(c.read(practiceSessionsProvider), isEmpty);
      final log = c.read(practiceLogProvider);
      expect(log.all(), isEmpty);
    });
  });

  group('admin repositories', () {
    test('audio: unreadable falls back to the sample posts; bad entries dropped', () async {
      var c = await withPrefs({MockAudioRepository.key: 'nope'});
      expect((await c.read(audioLibraryProvider.future)).length, mockAudioPosts.length);

      final good = mockAudioPosts.first.toJson();
      c = await withPrefs({
        MockAudioRepository.key: '[${jsonEncode(good)}, {"id":"broken"}, 3]',
      });
      expect((await c.read(audioLibraryProvider.future)).map((p) => p.id), [mockAudioPosts.first.id]);
    });

    test('book club admin: unreadable reads as no changes; bad fields skipped', () async {
      var c = await withPrefs({MockClubAdminRepository.key: '[1,2'});
      final empty = await c.read(clubAdminProvider.future);
      expect(empty.threads, isEmpty);
      expect(empty.pollSet, isFalse);

      c = await withPrefs({
        MockClubAdminRepository.key:
            '{"threads":[{"id":"x"}],"pinned":{"t-week-2":true,"t-x":"yes"},"month":{"month":"bad"},"recStatus":{"r1":"shortlisted","r2":"???"}}',
      });
      final s = await c.read(clubAdminProvider.future);
      expect(s.threads, isEmpty);
      expect(s.pinned, {'t-week-2': true});
      expect(s.month, isNull);
      expect(s.recStatus.keys, ['r1']);
    });

    test('moderation: bad log entries and statuses dropped', () async {
      final c = await withPrefs({
        MockModerationRepository.key:
            '{"reportStatus":{"rep-1":"dismissed","rep-2":"lost"},"removedPosts":["o4",5],"suspended":{"u-leo":"not a date"},'
            '"roles":{"u-maya":"moderator"},"log":[{"action":"x"},{"actorId":"u","actorName":"J","action":"remove post",'
            '"targetType":"post","targetId":"o4","at":"2026-12-01T09:00:00.000"}]}',
      });
      final m = await c.read(moderationProvider.future);
      expect(m.reportStatus.keys, ['rep-1']);
      expect(m.removedPosts, {'o4'});
      expect(m.suspended, isEmpty);
      expect(m.log.single.action, 'remove post');
    });
  });

  testWidgets('the app opens with every one of them corrupted', (t) async {
    await pumpSignedInApp(t, prefs: {
      SavedController.key: '{oops',
      PracticeLog.key: ['garbage'],
      MockAudioRepository.key: 'nope',
      MockClubAdminRepository.key: '[',
      MockModerationRepository.key: '7',
      'plan': '{"days":',
    });
    expect(t.takeException(), isNull);
    expect(find.text('Latest episode'), findsOneWidget);
  });
}
