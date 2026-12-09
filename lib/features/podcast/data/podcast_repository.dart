import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_podcast.dart';
import 'episode.dart';

abstract interface class PodcastRepository {
  Future<PodcastShow> getShow();

  /// Newest first.
  Future<List<Episode>> getEpisodes();
  Future<Episode?> getEpisode(String id);
}

class MockPodcastRepository implements PodcastRepository {
  const MockPodcastRepository();

  @override
  Future<PodcastShow> getShow() async => mockShow;

  @override
  Future<List<Episode>> getEpisodes() async =>
      [...mockEpisodes]..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

  @override
  Future<Episode?> getEpisode(String id) async =>
      mockEpisodes.where((e) => e.id == id).firstOrNull;
}

final podcastRepositoryProvider = Provider<PodcastRepository>(
  (ref) => const MockPodcastRepository(),
);

final podcastShowProvider = FutureProvider<PodcastShow>(
  (ref) => ref.watch(podcastRepositoryProvider).getShow(),
);

final episodesProvider = FutureProvider<List<Episode>>(
  (ref) => ref.watch(podcastRepositoryProvider).getEpisodes(),
);

final latestEpisodeProvider = FutureProvider<Episode?>(
  (ref) async => (await ref.watch(episodesProvider.future)).firstOrNull,
);

final episodeProvider = FutureProvider.family<Episode?, String>(
  (ref, id) => ref.watch(podcastRepositoryProvider).getEpisode(id),
);
