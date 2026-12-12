import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../breathing/data/practice_log.dart';

/// A session that just finished and may be reflected on.
class FinishedSession {
  const FinishedSession({required this.sessionId, required this.label, required this.title});

  /// [PracticeSession.id] the entry links to.
  final String sessionId;

  /// "Rain · Ocean · 12 min", kept on the entry.
  final String label;

  /// Headline on the finish sheet: "12 minutes of Rain · Ocean".
  final String title;
}

/// When a finish screen offers "Write a reflection". Never forced.
abstract final class ReflectionRules {
  static const minSoundSeconds = 5 * 60;

  /// Breathing: any saved (finished) session. Sounds: 5 minutes or more.
  /// Stan's audio: only when played to the end. Podcast episodes: never.
  static bool offers(String type, int seconds, {bool completed = false}) => switch (type) {
        PracticeSession.breathing => seconds >= PracticeLog.minSeconds,
        PracticeSession.sound => seconds >= minSoundSeconds,
        PracticeSession.audio => completed,
        _ => false,
      };
}

/// Sounds and Stan's audio finish in the background (the mixer, the
/// player), so they post here and the app shows a small finish sheet.
/// Breathing has its own finish screen.
class ReflectionOffers extends Notifier<FinishedSession?> {
  @override
  FinishedSession? build() => null;

  void offer(FinishedSession s) => state = s;
  void clear() => state = null;
}

final reflectionOfferProvider =
    NotifierProvider<ReflectionOffers, FinishedSession?>(ReflectionOffers.new);
