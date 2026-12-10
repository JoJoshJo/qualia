import 'package:shared_preferences/shared_preferences.dart';

/// Remembers where you stopped in each episode / audio post, on the phone.
class ResumeStore {
  ResumeStore(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'resume:';

  /// Positions this early aren't worth resuming.
  static const minPosition = Duration(seconds: 5);

  /// This close to the end counts as finished, so it starts over next time.
  static const finishedWithin = Duration(seconds: 15);

  Duration? positionFor(String key) {
    final ms = _prefs.getInt('$_prefix$key');
    return ms == null ? null : Duration(milliseconds: ms);
  }

  Future<void> save(String key, Duration position, {Duration? duration}) {
    final finished = duration != null && duration > Duration.zero && position >= duration - finishedWithin;
    if (position < minPosition || finished) return clear(key);
    return _prefs.setInt('$_prefix$key', position.inMilliseconds);
  }

  Future<void> clear(String key) => _prefs.remove('$_prefix$key');
}
