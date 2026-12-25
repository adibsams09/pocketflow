/// Date helpers. Dates in the database are plain dates ("2026-11-26"),
/// so the app works with dates at midnight and counts whole days.
class AppDates {
  AppDates._();

  /// true = Bahasa Melayu month names. Set by LanguageProvider.
  static bool malay = false;

  static const _monthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _monthsMs = [
    'Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun',
    'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis',
  ];
  static const _monthsLongEn = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _monthsLongMs = [
    'Januari', 'Februari', 'Mac', 'April', 'Mei', 'Jun',
    'Julai', 'Ogos', 'September', 'Oktober', 'November', 'Disember',
  ];

  static List<String> get _months => malay ? _monthsMs : _monthsEn;

  /// Full month name, e.g. "December" / "Disember" (month 1–12).
  static String monthName(int month) => (malay ? _monthsLongMs : _monthsLongEn)[month - 1];

  /// "December 2026" / "Disember 2026"
  static String formatMonthLong(DateTime d) => '${monthName(d.month)} ${d.year}';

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
  static DateTime addOneMonth(DateTime d) => addMonths(d, 1);

  /// Same day [months] later, clamped to the month's last day.
  static DateTime addMonths(DateTime d, int months) {
    final last = DateTime(d.year, d.month + months + 1, 0).day;
    return DateTime(d.year, d.month + months, d.day > last ? last : d.day);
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
    if (diff.inMinutes < 1) return malay ? 'Baru sahaja' : 'Just now';
    if (diff.inMinutes < 60) return malay ? '${diff.inMinutes} min lalu' : '${diff.inMinutes} min ago';
    if (diff.inHours < 24 && current.day == time.day) {
      return malay ? '${diff.inHours} jam lalu' : '${diff.inHours} h ago';
    }
    final days = daysBetween(time, current);
    if (days == 1) return malay ? 'Semalam' : 'Yesterday';
    return format(time);
  }
}
