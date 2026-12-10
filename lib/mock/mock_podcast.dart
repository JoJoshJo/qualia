import '../features/podcast/data/episode.dart';
import 'mock_assets.dart';

const mockShow = PodcastShow(
  title: 'The Qualia Experience',
  description: 'Conversations about consciousness, meaning and the inner life, '
      'hosted by Stan.',
  coverAsset: Photos.logo,
);

final mockEpisodes = <Episode>[
  Episode(
    id: 'ep-24',
    audioAsset: MockAudio.sampleVoice,
    number: 24,
    title: 'What is it like to be you?',
    description: 'Stan explores the hard problem of consciousness and why your '
        'inner experience might be the most mysterious thing in the universe.',
    imageAsset: Photos.logo,
    durationSec: 52 * 60,
    publishedAt: DateTime(2026, 12, 4),
  ),
  Episode(
    id: 'ep-23',
    audioAsset: MockAudio.sampleVoice,
    number: 23,
    title: 'The art of doing nothing',
    description: 'On rest, boredom and the quiet spaces where ideas arrive.',
    imageAsset: Photos.logo,
    durationSec: 47 * 60,
    publishedAt: DateTime(2026, 11, 20),
  ),
  Episode(
    id: 'ep-22',
    audioAsset: MockAudio.sampleVoice,
    number: 22,
    title: 'Who is the one who watches?',
    description: 'A conversation about the self, attention and the observer.',
    imageAsset: Photos.logo,
    durationSec: 61 * 60,
    publishedAt: DateTime(2026, 11, 6),
  ),
  Episode(
    id: 'ep-21',
    audioAsset: MockAudio.sampleVoice,
    number: 21,
    title: 'Wonder as a practice',
    description: 'Relearning how to be astonished by ordinary things.',
    imageAsset: Photos.logo,
    durationSec: 44 * 60,
    publishedAt: DateTime(2026, 10, 23),
  ),
  Episode(
    id: 'ep-20',
    audioAsset: MockAudio.sampleVoice,
    number: 20,
    title: 'Nature and the quiet mind',
    description: 'Why time outdoors changes the way we think and feel.',
    imageAsset: Photos.logo,
    durationSec: 39 * 60,
    publishedAt: DateTime(2026, 10, 9),
  ),
];
