/// Sleep timer choices: a number of minutes, or the end of the current track.
class SleepTimerChoice {
  const SleepTimerChoice.minutes(int this.minutes) : endOfTrack = false;
  const SleepTimerChoice.endOfTrack()
      : minutes = null,
        endOfTrack = true;

  final int? minutes;
  final bool endOfTrack;

  static const options = [
    SleepTimerChoice.minutes(15),
    SleepTimerChoice.minutes(30),
    SleepTimerChoice.minutes(45),
    SleepTimerChoice.minutes(60),
    SleepTimerChoice.endOfTrack(),
  ];

  String get label => endOfTrack ? 'End of track' : '$minutes min';
}

/// State of the one sleep timer shared by the player and the sound mixer.
class SleepTimerState {
  const SleepTimerState.off()
      : endsAt = null,
        endOfTrack = false;
  const SleepTimerState.at(DateTime this.endsAt) : endOfTrack = false;
  const SleepTimerState.endOfTrack()
      : endsAt = null,
        endOfTrack = true;

  final DateTime? endsAt;
  final bool endOfTrack;

  bool get active => endsAt != null || endOfTrack;

  /// Everything fades out over this long before the timer stops it.
  static const fade = Duration(seconds: 10);

  Duration? remaining(DateTime now) {
    final end = endsAt;
    if (end == null) return null;
    final left = end.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Volume multiplier (1 → 0) for the last [fade] before the end.
  static double fadeVolume(Duration remaining) {
    if (remaining <= Duration.zero) return 0;
    if (remaining >= fade) return 1;
    return remaining.inMilliseconds / fade.inMilliseconds;
  }
}
