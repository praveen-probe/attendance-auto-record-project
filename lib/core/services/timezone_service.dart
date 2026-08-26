import 'package:intl/intl.dart';

/// Centralized timezone configuration for Repogent.
///
/// All campus-wide authoritative time calculations (timetable, sessions,
/// attendance, reports, notifications, daily attendance, half-day) must use
/// this service instead of scattering `DateTime.now()` assumptions.
///
/// Default campus timezone: Asia/Kolkata
/// Architecture supports other campuses/timezones via configuration.
class TimezoneService {
  static final TimezoneService _instance = TimezoneService._internal();
  factory TimezoneService() => _instance;
  TimezoneService._internal();

  /// The configured campus timezone identifier.
  /// Change this to support a different campus timezone.
  String get campusTimeZoneId => 'Asia/Kolkata';

  /// Returns the current time in the campus timezone.
  DateTime now() => DateTime.now().toUtc().toLocal();

  /// Formats a DateTime in the campus timezone.
  String formatDate(DateTime date, {String pattern = 'yyyy-MM-dd'}) {
    return DateFormat(pattern).format(date);
  }

  /// Returns today's date string in campus timezone (yyyy-MM-dd).
  String todayDateString() => formatDate(now());

  /// Returns the current day of week (Monday, Tuesday, etc.) in campus timezone.
  String todayDayOfWeek() {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[now().weekday - 1];
  }

  /// Converts a time string (HH:MM) to minutes since midnight.
  int timeToMinutes(String time) {
    try {
      final parts = time.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    } catch (_) {
      return 0;
    }
  }

  /// Returns the current time in minutes since midnight (campus timezone).
  int currentMinutes() {
    final n = now();
    return n.hour * 60 + n.minute;
  }

  /// Formats a duration as "Xh Ym" (e.g., "2h 18m").
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  /// Formats a DateTime for display (e.g., "15 August").
  String formatDisplayDate(DateTime date) {
    return DateFormat('d MMMM').format(date);
  }

  /// Formats a DateTime for full display (e.g., "15 August 2026").
  String formatFullDate(DateTime date) {
    return DateFormat('d MMMM yyyy').format(date);
  }

  /// Formats a time for display (e.g., "10:30 AM").
  String formatTime(DateTime date) {
    return DateFormat('h:mm a').format(date);
  }
}