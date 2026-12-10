/// Paths to the bundled photos in assets/images/photos.
abstract final class Photos {
  static const _dir = 'assets/images/photos';

  static const loginBg = '$_dir/login-bg.jpg';
  static const logo = 'assets/images/logo/qualia-logo.png';

  static const journeyWhoAmI = '$_dir/journey-who-am-i.jpg';
  static const journeyFindingMeaning = '$_dir/journey-finding-meaning.jpg';
  static const journeyReturningToNature = '$_dir/journey-returning-to-nature.jpg';
  static const journeyArtOfWonder = '$_dir/journey-art-of-wonder.jpg';

  static const categoryMeditate = '$_dir/category-meditate.jpg';
  static const categoryWalks = '$_dir/category-walks.jpg';
  static const categorySoundscapes = '$_dir/category-soundscapes.jpg';
  static const categoryGroups = '$_dir/category-groups.jpg';

  static const soundscapeRain = '$_dir/soundscape-rain.jpg';
  static const soundscapeOcean = '$_dir/soundscape-ocean.jpg';
  static const soundscapeForest = '$_dir/soundscape-forest.jpg';
  static const soundscapeNight = '$_dir/soundscape-night.jpg';

  static const empty1 = '$_dir/empty-1.jpg';
  static const empty2 = '$_dir/empty-2.jpg';
  static const empty3 = '$_dir/empty-3.jpg';
}

/// Test-only audio. REMOVE BEFORE LAUNCH (non-commercial licence, see
/// assets/CREDITS.md). Every mock episode and audio post plays this.
abstract final class MockAudio {
  static const sampleVoice = 'assets/audio/sample/sample-voice-breathing.m4a';
}
