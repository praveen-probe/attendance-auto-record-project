import 'package:logger/logger.dart';
import '../models/timetable_entry.dart';
import '../models/zone.dart';
import 'firebase_service.dart';

/// Timetable Engine Service
///
/// Handles:
/// - Automatic current period detection
/// - Teacher's today's timetable
/// - Student's today's timetable
/// - Timetable to Zone auto-mapping
/// - Duplicate prevention
class TimetableEngineService {
  static final TimetableEngineService _instance = TimetableEngineService._internal();
  factory TimetableEngineService() => _instance;
  TimetableEngineService._internal();

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();

  /// Get today's day of week (Monday, Tuesday, etc.)
  String getTodayDayOfWeek() {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[DateTime.now().weekday - 1];
  }

  /// Parse time string "HH:MM" to minutes since midnight
  int parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    } catch (_) {
      return 0;
    }
  }

  /// Get the current period for a department/year/section
  /// Returns null if no class is currently in session
  Future<TimetableEntry?> getCurrentPeriod({
    required String department,
    required String year,
    required String section,
  }) async {
    try {
      final today = getTodayDayOfWeek();
      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      final entries = await _firebaseService
          .getTimetableEntries(
            department: department,
            year: year,
            section: section,
            dayOfWeek: today,
          )
          .first;

      for (final entry in entries) {
        final start = parseTimeToMinutes(entry.startTime);
        final end = parseTimeToMinutes(entry.endTime);
        if (currentMinutes >= start && currentMinutes <= end) {
          return entry;
        }
      }
      return null;
    } catch (e) {
      _logger.e('Error getting current period: $e');
      return null;
    }
  }

  /// Get the next upcoming period for a department/year/section
  Future<TimetableEntry?> getNextPeriod({
    required String department,
    required String year,
    required String section,
  }) async {
    try {
      final today = getTodayDayOfWeek();
      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      final entries = await _firebaseService
          .getTimetableEntries(
            department: department,
            year: year,
            section: section,
            dayOfWeek: today,
          )
          .first;

      final upcoming = entries
          .where((e) => parseTimeToMinutes(e.startTime) > currentMinutes)
          .toList()
        ..sort((a, b) => parseTimeToMinutes(a.startTime).compareTo(parseTimeToMinutes(b.startTime)));

      return upcoming.isNotEmpty ? upcoming.first : null;
    } catch (e) {
      _logger.e('Error getting next period: $e');
      return null;
    }
  }

  /// Get teacher's today's timetable
  Future<List<TimetableEntry>> getTeacherTodayTimetable(String teacherId) async {
    try {
      final today = getTodayDayOfWeek();
      final entries = await _firebaseService
          .getTimetableEntries(dayOfWeek: today)
          .first;

      return entries
          .where((e) => e.teacherId == teacherId)
          .toList()
        ..sort((a, b) => a.periodNo.compareTo(b.periodNo));
    } catch (e) {
      _logger.e('Error getting teacher timetable: $e');
      return [];
    }
  }

  /// Get student's today's timetable
  Future<List<TimetableEntry>> getStudentTodayTimetable({
    required String department,
    required String year,
    required String section,
  }) async {
    try {
      final today = getTodayDayOfWeek();
      final entries = await _firebaseService
          .getTimetableEntries(
            department: department,
            year: year,
            section: section,
            dayOfWeek: today,
          )
          .first;

      return entries
        ..sort((a, b) => a.periodNo.compareTo(b.periodNo));
    } catch (e) {
      _logger.e('Error getting student timetable: $e');
      return [];
    }
  }

  /// Auto-generate zones from timetable entries
  /// This creates Zone records for each timetable entry
  /// to enable BLE-based attendance
  Future<List<Zone>> generateZonesFromTimetable({
    required List<TimetableEntry> entries,
    required List<String> studentIds,
  }) async {
    final zones = <Zone>[];
    final existingZones = await _firebaseService.getZones().first;

    for (final entry in entries) {
      // Check if zone already exists for this entry
      final exists = existingZones.any((z) =>
          z.department == entry.department &&
          z.year == entry.year &&
          z.section == entry.section &&
          z.dayOfWeek == entry.dayOfWeek &&
          z.periodNo == entry.periodNo);

      if (exists) continue; // Skip duplicates

      final zone = Zone(
        zoneId: '',
        section: entry.section,
        assignedTeacherId: entry.teacherId,
        periodNo: entry.periodNo,
        dayOfWeek: entry.dayOfWeek,
        startTime: entry.startTime,
        endTime: entry.endTime,
        studentWhitelist: studentIds,
        backupTeacherOrder: const [],
        department: entry.department,
        year: entry.year,
        subject: entry.subject,
        teacherName: entry.teacherName,
        semester: entry.semester,
        enabled: true,
      );
      zones.add(zone);
    }

    return zones;
  }

  /// Create zones from timetable entries in Firestore
  Future<void> createZonesFromTimetable({
    required List<TimetableEntry> entries,
    required List<String> studentIds,
  }) async {
    final zones = await generateZonesFromTimetable(
      entries: entries,
      studentIds: studentIds,
    );

    for (final zone in zones) {
      await _firebaseService.createZone(zone);
    }

    _logger.i('Created ${zones.length} zones from timetable');
  }

  /// Check for timetable conflicts
  /// Returns a list of conflict descriptions
  Future<List<String>> validateTimetable(List<TimetableEntry> entries) async {
    final conflicts = <String>[];
    final allEntries = await _firebaseService.getTimetableEntries().first;
    final combined = [...allEntries, ...entries];

    // Check for duplicate teacher in same time slot
    for (final entry in entries) {
      final teacherConflicts = combined.where((e) =>
          e.teacherId == entry.teacherId &&
          e.dayOfWeek == entry.dayOfWeek &&
          e.periodNo == entry.periodNo &&
          e.id != entry.id);
      if (teacherConflicts.isNotEmpty) {
        conflicts.add('Teacher ${entry.teacherName ?? entry.teacherId} has multiple classes at ${entry.dayOfWeek} P${entry.periodNo}');
      }

      // Check for duplicate classroom
      if (entry.roomId != null) {
        final roomConflicts = combined.where((e) =>
            e.roomId == entry.roomId &&
            e.dayOfWeek == entry.dayOfWeek &&
            e.periodNo == entry.periodNo &&
            e.id != entry.id);
        if (roomConflicts.isNotEmpty) {
          conflicts.add('Room ${entry.roomId} is used by multiple classes at ${entry.dayOfWeek} P${entry.periodNo}');
        }
      }

      // Check for duplicate section
      final sectionConflicts = combined.where((e) =>
          e.department == entry.department &&
          e.year == entry.year &&
          e.section == entry.section &&
          e.dayOfWeek == entry.dayOfWeek &&
          e.periodNo == entry.periodNo &&
          e.id != entry.id);
      if (sectionConflicts.isNotEmpty) {
        conflicts.add('Section ${entry.department} ${entry.year}${entry.section} has multiple classes at ${entry.dayOfWeek} P${entry.periodNo}');
      }
    }

    return conflicts;
  }

  /// Get all students for a department/year/section
  Future<List<String>> getStudentIdsForSection({
    required String department,
    required String year,
    required String section,
  }) async {
    try {
      final users = await _firebaseService.getAllUsers();
      return users
          .where((u) =>
              u.role == 'student' &&
              u.department == department &&
              u.year == year &&
              u.section == section)
          .map((u) => u.uid)
          .toList();
    } catch (e) {
      _logger.e('Error getting student IDs: $e');
      return [];
    }
  }
}