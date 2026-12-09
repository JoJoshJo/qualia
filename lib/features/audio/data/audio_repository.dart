import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_audio.dart';
import 'audio_post.dart';

abstract interface class AudioRepository {
  /// Published posts, newest first.
  Future<List<AudioPost>> getPosts({AudioCategory? category});
  Future<AudioPost?> getPost(String id);
}

class MockAudioRepository implements AudioRepository {
  const MockAudioRepository();

  @override
  Future<List<AudioPost>> getPosts({AudioCategory? category}) async => [
        for (final p in mockAudioPosts)
          if (category == null || p.category == category) p,
      ]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  @override
  Future<AudioPost?> getPost(String id) async =>
      mockAudioPosts.where((p) => p.id == id).firstOrNull;
}

final audioRepositoryProvider = Provider<AudioRepository>(
  (ref) => const MockAudioRepository(),
);

final audioPostsProvider = FutureProvider<List<AudioPost>>(
  (ref) => ref.watch(audioRepositoryProvider).getPosts(),
);

final newestAudioProvider = FutureProvider<AudioPost?>(
  (ref) async => (await ref.watch(audioPostsProvider.future)).firstOrNull,
);

final audioPostProvider = FutureProvider.family<AudioPost?, String>(
  (ref, id) => ref.watch(audioRepositoryProvider).getPost(id),
);
