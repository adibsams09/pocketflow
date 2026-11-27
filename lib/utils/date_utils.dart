/// Date helpers. Dates in the database are plain dates ("2026-11-26"),
/// so the app works with dates at midnight and counts whole days.
class AppDates {
  AppDates._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Today's date without the time.
  static DateTime today() => dateOnly(DateTime.now());

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "2026-11-26" -> DateTime(2026, 11, 26)
  static DateTime parseDb(String value) {
    final p = value.split('T').first.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  /// DateTime(2026, 11, 26) -> "2026-11-26"
  static String toDb(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// Whole days from [from] to [to] (to − from). Negative if [to] is earlier.
  /// Uses UTC so daylight-saving changes can never shift the count.
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  static DateTime firstOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  static DateTime firstOfPreviousMonth(DateTime d) => DateTime(d.year, d.month - 1, 1);

  static DateTime lastOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

  /// Same day next month, clamped to the month's last day (31 Jan -> 28/29 Feb).
  static DateTime addOneMonth(DateTime d) {
    final last = DateTime(d.year, d.month + 2, 0).day;
    return DateTime(d.year, d.month + 1, d.day > last ? last : d.day);
  }

  static bool isWithin(DateTime d, DateTime start, DateTime end) {
    final x = dateOnly(d);
    return !x.isBefore(dateOnly(start)) && !x.isAfter(dateOnly(end));
  }

  /// "26 Nov 2026"
  static String format(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "26 Nov"
  static String formatShort(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  /// "Nov 2026"
  static String formatMonth(DateTime d) => '${_months[d.month - 1]} ${d.year}';

  /// "Just now", "5 min ago", "3 h ago", "Yesterday", or a date.
  static String formatRelative(DateTime time, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final diff = current.difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24 && current.day == time.day) return '${diff.inHours} h ago';
    final days = daysBetween(time, current);
    if (days == 1) return 'Yesterday';
    return format(time);
  }
}
