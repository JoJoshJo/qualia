import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_audio.dart';
import '../../admin/state/admin_controller.dart';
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

/// Published posts, newest first. Stan's audio lives in the admin store
/// (seeded with the mock posts), so publishing shows here at once.
final audioPostsProvider = FutureProvider<List<AudioPost>>(
  (ref) async => ref.watch(adminProvider.select((a) => a.published)),
);

final newestAudioProvider = FutureProvider<AudioPost?>(
  (ref) async => (await ref.watch(audioPostsProvider.future)).firstOrNull,
);

/// Any post by id, drafts included (admin preview).
final audioPostProvider = FutureProvider.family<AudioPost?, String>(
  (ref, id) async => ref.watch(adminProvider.select((a) => a.audio.where((p) => p.id == id).firstOrNull)),
);
