/// Dates as people read them, without extra packages.
abstract final class DateText {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// "Mon, 2 Dec 2026"
  static String date(DateTime d) =>
      '${_days.elementAt(d.weekday - 1)}, ${d.day} ${_months.elementAt(d.month - 1)} ${d.year}';

  /// "3:30 PM"
  static String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Mon, 2 Dec 2026 · 3:30 PM"
  static String full(DateTime d) => '${date(d)} · ${time(d)}';

  /// "in 3 days", "tomorrow", "in 5 hours", "started 1 hour ago" ...
  static String countdown(DateTime d) {
    final now = DateTime.now();
    final diff = d.difference(now);
    if (diff.isNegative) {
      final ago = now.difference(d);
      return ago.inHours < 1 ? 'happening now' : 'was ${ago.inDays >= 1 ? '${ago.inDays} day(s)' : '${ago.inHours} hour(s)'} ago';
    }
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final days = day.difference(today).inDays;
    if (days == 0) {
      return diff.inHours >= 1 ? 'today, in ${diff.inHours} hour(s)' : 'in ${diff.inMinutes} minutes';
    }
    if (days == 1) return 'tomorrow';
    return 'in $days days';
  }
}
