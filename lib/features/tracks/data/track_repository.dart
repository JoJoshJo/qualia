import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_tracks.dart';
import 'track.dart';

abstract interface class TrackRepository {
  /// All published tracks, optionally filtered by category slug.
  Future<List<Track>> getTracks({String? categorySlug});
  Future<Track?> getById(String id);
}

class MockTrackRepository implements TrackRepository {
  const MockTrackRepository();

  @override
  Future<List<Track>> getTracks({String? categorySlug}) async => categorySlug == null
      ? mockTracks
      : mockTracks.where((t) => t.categorySlug == categorySlug).toList();

  @override
  Future<Track?> getById(String id) async =>
      mockTracks.where((t) => t.id == id).firstOrNull;
}

/// Swap the implementation here when the backend lands.
final trackRepositoryProvider = Provider<TrackRepository>(
  (ref) => const MockTrackRepository(),
);

final tracksProvider = FutureProvider.family<List<Track>, String?>(
  (ref, categorySlug) =>
      ref.watch(trackRepositoryProvider).getTracks(categorySlug: categorySlug),
);
