/// Small date / duration formatters (no intl dependency needed yet).
abstract final class Format {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String monthName(DateTime d) => _months[d.month - 1];

  /// "8 Dec"
  static String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';

  /// "12 min", or "1 h 5 min"
  static String duration(int seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  /// "Today", "Yesterday", "3 days ago", else "8 Dec"
  static String relative(DateTime d, {DateTime? now}) {
    DateTime day(DateTime x) => DateTime(x.year, x.month, x.day);
    final days = day(now ?? DateTime.now()).difference(day(d)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    return shortDate(d);
  }
}
