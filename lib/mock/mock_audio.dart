import '../features/audio/data/audio_post.dart';
import 'mock_assets.dart';

final mockAudioPosts = <AudioPost>[
  AudioPost(
    id: 'a-watching-the-watcher',
    audioAsset: MockAudio.sampleVoice,
    title: 'Watching the watcher',
    description: 'A guided meditation on noticing the one who notices.',
    category: AudioCategory.meditation,
    coverAsset: Photos.categoryMeditate,
    durationSec: 12 * 60,
    publishedAt: DateTime(2026, 12, 6),
  ),
  AudioPost(
    id: 'a-sunset-sit-spot',
    audioAsset: MockAudio.sampleVoice,
    title: 'Sunset sit spot',
    description: 'Sit somewhere outside and let the light change around you.',
    category: AudioCategory.meditation,
    coverAsset: Photos.categoryWalks,
    durationSec: 9 * 60,
    publishedAt: DateTime(2026, 11, 22),
  ),
  AudioPost(
    id: 'a-why-we-cant-rest',
    audioAsset: MockAudio.sampleVoice,
    title: 'Why we can\'t rest',
    description: 'A short talk on stress, stillness and giving yourself permission.',
    category: AudioCategory.talk,
    coverAsset: Photos.journeyFindingMeaning,
    durationSec: 18 * 60,
    publishedAt: DateTime(2026, 11, 8),
  ),
  AudioPost(
    id: 'a-into-the-night',
    audioAsset: MockAudio.sampleVoice,
    title: 'Into the night',
    description: 'A slow body scan to help you fall asleep.',
    category: AudioCategory.sleep,
    coverAsset: Photos.soundscapeNight,
    durationSec: 25 * 60,
    publishedAt: DateTime(2026, 10, 25),
  ),
];
