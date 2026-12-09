import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mock/mock_journeys.dart';
import 'journey.dart';

abstract interface class JourneyRepository {
  Future<List<Journey>> getJourneys();
  Future<Journey?> getFeatured();
  Future<Journey?> getById(String id);
}

class MockJourneyRepository implements JourneyRepository {
  const MockJourneyRepository();

  @override
  Future<List<Journey>> getJourneys() async => mockJourneys;

  @override
  Future<Journey?> getFeatured() async =>
      mockJourneys.where((j) => j.isFeatured).firstOrNull;

  @override
  Future<Journey?> getById(String id) async =>
      mockJourneys.where((j) => j.id == id).firstOrNull;
}

/// Swap the implementation here when the backend lands.
final journeyRepositoryProvider = Provider<JourneyRepository>(
  (ref) => const MockJourneyRepository(),
);

final journeysProvider = FutureProvider<List<Journey>>(
  (ref) => ref.watch(journeyRepositoryProvider).getJourneys(),
);

final featuredJourneyProvider = FutureProvider<Journey?>(
  (ref) => ref.watch(journeyRepositoryProvider).getFeatured(),
);
