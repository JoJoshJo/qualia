import 'package:flutter_test/flutter_test.dart';
import 'package:qualia/features/journeys/data/journey_repository.dart';
import 'package:qualia/features/tracks/data/track_repository.dart';

void main() {
  test('mock journey repo returns a featured journey', () async {
    final featured = await const MockJourneyRepository().getFeatured();
    expect(featured?.title, 'Who am I?');
  });

  test('mock track repo filters by category', () async {
    final tracks = await const MockTrackRepository().getTracks(categorySlug: 'soundscapes');
    expect(tracks, isNotEmpty);
    expect(tracks.every((t) => t.categorySlug == 'soundscapes'), isTrue);
  });
}
