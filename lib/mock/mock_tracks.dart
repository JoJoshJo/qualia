import '../features/tracks/data/track.dart';
import 'mock_assets.dart';

const mockTracks = <Track>[
  Track(
    id: 't-sunset-sit-spot',
    title: 'Sunset sit spot',
    creatorName: 'Stan',
    kind: TrackKind.sitSpot,
    categorySlug: 'walks',
    coverAsset: Photos.categoryWalks,
    durationSec: 9 * 60,
  ),
  Track(
    id: 't-watching-the-watcher',
    title: 'Watching the watcher',
    creatorName: 'Stan',
    kind: TrackKind.meditation,
    categorySlug: 'meditate',
    coverAsset: Photos.categoryMeditate,
    durationSec: 12 * 60,
  ),
  Track(
    id: 't-rain',
    title: 'Rain on the roof',
    creatorName: 'Qualia',
    kind: TrackKind.soundscape,
    categorySlug: 'soundscapes',
    coverAsset: Photos.soundscapeRain,
    durationSec: 30 * 60,
  ),
  Track(
    id: 't-ocean',
    title: 'Ocean at dusk',
    creatorName: 'Qualia',
    kind: TrackKind.soundscape,
    categorySlug: 'soundscapes',
    coverAsset: Photos.soundscapeOcean,
    durationSec: 25 * 60,
  ),
  Track(
    id: 't-forest',
    title: 'Morning forest',
    creatorName: 'Qualia',
    kind: TrackKind.soundscape,
    categorySlug: 'soundscapes',
    coverAsset: Photos.soundscapeForest,
    durationSec: 20 * 60,
  ),
  Track(
    id: 't-night',
    title: 'Night sky',
    creatorName: 'Qualia',
    kind: TrackKind.soundscape,
    categorySlug: 'soundscapes',
    coverAsset: Photos.soundscapeNight,
    durationSec: 40 * 60,
  ),
];
