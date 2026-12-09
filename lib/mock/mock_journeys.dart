import '../features/journeys/data/journey.dart';
import 'mock_assets.dart';

const mockJourneys = <Journey>[
  Journey(
    id: 'j-who-am-i',
    title: 'Who am I?',
    description: 'Identity, the self and consciousness',
    coverAsset: Photos.journeyWhoAmI,
    daysCount: 7,
    audioCount: 12,
    creatorName: 'Stan',
    isFeatured: true,
  ),
  Journey(
    id: 'j-finding-meaning',
    title: 'Finding meaning',
    description: 'What makes a life feel worth living',
    coverAsset: Photos.journeyFindingMeaning,
    daysCount: 10,
    audioCount: 14,
    creatorName: 'J',
  ),
  Journey(
    id: 'j-returning-to-nature',
    title: 'Returning to nature',
    description: 'Walks and sit spots to come back to your senses',
    coverAsset: Photos.journeyReturningToNature,
    daysCount: 5,
    audioCount: 7,
    creatorName: 'Stan',
  ),
  Journey(
    id: 'j-art-of-wonder',
    title: 'The art of wonder',
    description: 'Relearning how to be astonished',
    coverAsset: Photos.journeyArtOfWonder,
    daysCount: 7,
    audioCount: 9,
    creatorName: 'J',
  ),
];
