import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/prefs.dart';
import '../../../core/storage/safe_json.dart';
import '../../../mock/mock_audio.dart';
import 'audio_post.dart';

/// Stan's audio. Screens read it only through the providers below; the
/// admin writes through [AudioRepository.save] / [AudioRepository.delete].
abstract interface class AudioRepository {
  /// Published posts, newest first.
  Future<List<AudioPost>> getPosts({AudioCategory? category});

  /// Every post, drafts included (admin).
  Future<List<AudioPost>> getAll();

  /// Any post by id, drafts included.
  Future<AudioPost?> getPost(String id);

  /// Creates or replaces the post with [post]'s id.
  Future<void> save(AudioPost post);
  Future<void> delete(String id);
}

/// Mock: kept on the phone, seeded with the sample posts. Stands in for
/// the server, so it is kept when someone signs out.
class MockAudioRepository implements AudioRepository {
  MockAudioRepository(this._prefs);

  static const key = 'server.audio';

  final SharedPreferences _prefs;

  List<AudioPost> _load() {
    return SafeJson.list(SafeJson.string(_prefs, key), AudioPost.fromJson) ?? [...mockAudioPosts];
  }

  Future<void> _store(List<AudioPost> posts) =>
      _prefs.setString(key, jsonEncode([for (final p in posts) p.toJson()]));

  @override
  Future<List<AudioPost>> getPosts({AudioCategory? category}) async => [
        for (final p in _load())
          if (!p.isDraft && (category == null || p.category == category)) p,
      ]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  @override
  Future<List<AudioPost>> getAll() async => _load();

  @override
  Future<AudioPost?> getPost(String id) async => _load().where((p) => p.id == id).firstOrNull;

  @override
  Future<void> save(AudioPost post) => _store([for (final p in _load()) if (p.id != post.id) p, post]);

  @override
  Future<void> delete(String id) => _store([for (final p in _load()) if (p.id != id) p]);
}

/// Invalidated after every admin write, so everything below reloads.
final audioRepositoryProvider = Provider<AudioRepository>(
  (ref) => MockAudioRepository(ref.watch(sharedPreferencesProvider)),
);

/// Published posts, newest first.
final audioPostsProvider = FutureProvider<List<AudioPost>>(
  (ref) => ref.watch(audioRepositoryProvider).getPosts(),
);

final newestAudioProvider = FutureProvider<AudioPost?>(
  (ref) async => (await ref.watch(audioPostsProvider.future)).firstOrNull,
);

/// Every post, drafts included (admin).
final audioLibraryProvider = FutureProvider<List<AudioPost>>(
  (ref) => ref.watch(audioRepositoryProvider).getAll(),
);

/// Any post by id, drafts included (admin preview).
final audioPostProvider = FutureProvider.family<AudioPost?, String>(
  (ref, id) => ref.watch(audioRepositoryProvider).getPost(id),
);
