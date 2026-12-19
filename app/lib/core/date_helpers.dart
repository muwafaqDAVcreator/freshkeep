import 'package:intl/intl.dart';

/// Date helpers. Dates for expiry and meal plans are stored as `yyyy-MM-dd`.
class DateHelpers {
  DateHelpers._();

  static final _iso = DateFormat('yyyy-MM-dd');
  static final _pretty = DateFormat('EEE d MMM');
  static final _dayName = DateFormat('EEE');

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static String toIso(DateTime d) => _iso.format(d);
  static DateTime parse(String s) => dateOnly(DateTime.parse(s));
  static String pretty(DateTime d) => _pretty.format(d);
  static String dayName(DateTime d) => _dayName.format(d);

  static int daysUntil(DateTime d) => dateOnly(d).difference(today()).inDays;

  static DateTime startOfWeek(DateTime d) => dateOnly(d).subtract(Duration(days: d.weekday - 1));

  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// "Expired 2 days ago", "Expires today", "3 days left".
  static String expiryLabel(int days) {
    if (days < -1) return 'Expired ${-days} days ago';
    if (days == -1) return 'Expired yesterday';
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    return '$days days left';
  }

  static String timeAgo(DateTime? t) {
    if (t == null) return 'never';
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    return DateFormat('d MMM, HH:mm').format(t);
  }
}
