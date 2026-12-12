import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/core/format.dart';
import 'package:qualia/features/audio/data/audio_post.dart';
import 'package:qualia/features/audio/data/audio_repository.dart';
import 'package:qualia/features/book_club/data/book_club_repository.dart';
import 'package:qualia/features/podcast/data/podcast_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('podcast episodes come newest first', () async {
    final eps = await const MockPodcastRepository().getEpisodes();
    expect(eps, isNotEmpty);
    for (var i = 1; i < eps.length; i++) {
      expect(eps[i - 1].publishedAt.isAfter(eps[i].publishedAt), isTrue);
    }
    expect(await const MockPodcastRepository().getEpisode(eps.first.id), isNotNull);
  });

  test('Stan\'s audio: newest first, category filter', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = MockAudioRepository(await SharedPreferences.getInstance());
    final all = await repo.getPosts();
    for (var i = 1; i < all.length; i++) {
      expect(all[i - 1].publishedAt.isAfter(all[i].publishedAt), isTrue);
    }
    final talks = await repo.getPosts(category: AudioCategory.talk);
    expect(talks, isNotEmpty);
    expect(talks.every((p) => p.category == AudioCategory.talk), isTrue);
  });

  test('book club: open discussion first, then pinned, then recent', () async {
    final threads = await const MockBookClubRepository().getThreads();
    expect(threads.first.isOpenDiscussion, isTrue);
    final firstUnpinned = threads.indexWhere((t) => !t.isPinned);
    if (firstUnpinned != -1) {
      expect(threads.skip(firstUnpinned).every((t) => !t.isPinned), isTrue);
    }
  });

  test('book poll percentages add up', () async {
    final poll = await const MockBookClubRepository().getActivePoll();
    expect(poll, isNotNull);
    expect(poll!.options, hasLength(greaterThanOrEqualTo(3)));
    expect(poll.totalVotes, poll.votes.values.reduce((a, b) => a + b));
  });

  test('Format', () {
    expect(Format.duration(12 * 60), '12 min');
    expect(Format.duration(65 * 60), '1 h 5 min');
    final now = DateTime(2026, 12, 8, 10);
    expect(Format.relative(DateTime(2026, 12, 8, 1), now: now), 'Today');
    expect(Format.relative(DateTime(2026, 12, 7), now: now), 'Yesterday');
    expect(Format.relative(DateTime(2026, 12, 5), now: now), '3 days ago');
    expect(Format.relative(DateTime(2026, 11, 20), now: now), '20 Nov');
  });
}
