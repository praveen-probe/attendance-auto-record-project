import 'package:logger/logger.dart';
import '../models/user.dart';
import '../models/timetable_entry.dart';
import '../models/zone.dart';
import '../models/session.dart';
import 'firebase_service.dart';
import 'timetable_engine_service.dart';

/// Teacher Workload Management Service
///
/// Automatically maintains for each teacher:
/// - Subjects
/// - Department
/// - Years
/// - Sections
/// - Weekly Timetable
/// - Current Session
/// - Next Session
/// - Total Working Hours
/// - Assigned BLE Zones
class TeacherWorkloadService {
  static final TeacherWorkloadService _instance = TeacherWorkloadService._internal();
  factory TeacherWorkloadService() => _instance;
  TeacherWorkloadService._internal();

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();
  final TimetableEngineService _timetableEngine = TimetableEngineService();

  /// Get teacher's complete workload profile
  Future<TeacherWorkload> getTeacherWorkload(String teacherId) async {
    try {
      // Get teacher profile
      final users = await _firebaseService.getAllUsers();
      final teacher = users.where((u) => u.role == 'teacher' && 
          (u.teacherId == teacherId || u.employeeId == teacherId || u.uid == teacherId)).firstOrNull;

      if (teacher == null) {
        return TeacherWorkload.empty();
      }

      // Build the set of identifiers to match against for zones/timetables:
      // the teacher's UID is always present and is the most reliable, but we
      // also include teacherId/employeeId (which admins may have used when
      // assigning zones or timetable entries).
      final teacherIds = <String>{
        teacher.uid,
        if (teacher.teacherId != null && teacher.teacherId!.trim().isNotEmpty) teacher.teacherId!.trim(),
        if (teacher.employeeId != null && teacher.employeeId!.trim().isNotEmpty) teacher.employeeId!.trim(),
        teacher.name.trim().toLowerCase(),
      };

      // Get ALL zones and filter in memory — the admin may have entered the
      // teacher's ID, employee ID, or teacher's name in the zone form.
      final allZones = await _firebaseService.getZones().first;
      final zones = allZones.where((z) {
        final zoneId = z.assignedTeacherId.trim();
        final zoneIdLower = zoneId.toLowerCase();
        return teacherIds.contains(zoneId) ||
               teacherIds.any((id) => id.toLowerCase() == zoneIdLower) ||
               (z.teacherName?.trim().isNotEmpty == true &&
                   teacherIds.contains(z.teacherName!.trim().toLowerCase()));
      }).toList();

      // Get ALL timetable entries and filter by teacherId OR teacherName.
      final allTimetable = await _firebaseService.getTimetableEntries().first;
      final timetable = allTimetable.where((e) {
        final entryId = e.teacherId.trim();
        final entryIdLower = entryId.toLowerCase();
        return teacherIds.contains(entryId) ||
               teacherIds.any((id) => id.toLowerCase() == entryIdLower) ||
               (e.teacherName?.trim().isNotEmpty == true &&
                   teacherIds.contains(e.teacherName!.trim().toLowerCase()));
      }).toList();

      // Get teacher's sessions by uid (sessions always use the auth uid)
      final sessions = await _firebaseService.getSessionsByTeacher(teacher.uid).first;

      // Get current and next period
      final today = _timetableEngine.getTodayDayOfWeek();
      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      final todayEntries = timetable.where((e) => e.dayOfWeek == today).toList()
        ..sort((a, b) => a.periodNo.compareTo(b.periodNo));

      TimetableEntry? currentPeriod;
      TimetableEntry? nextPeriod;

      for (final entry in todayEntries) {
        final start = _timetableEngine.parseTimeToMinutes(entry.startTime);
        final end = _timetableEngine.parseTimeToMinutes(entry.endTime);
        if (currentMinutes >= start && currentMinutes <= end) {
          currentPeriod = entry;
        } else if (start > currentMinutes && nextPeriod == null) {
          nextPeriod = entry;
        }
      }

      // Calculate total working hours per week
      final totalMinutes = timetable.fold<int>(0, (sum, e) {
        final start = _timetableEngine.parseTimeToMinutes(e.startTime);
        final end = _timetableEngine.parseTimeToMinutes(e.endTime);
        return sum + (end - start);
      });
      final totalHours = totalMinutes / 60;

      // Get unique subjects, years, sections
      final subjects = timetable.map((e) => e.subject).where((s) => s.isNotEmpty).toSet().toList();
      final years = timetable.map((e) => e.year).where((y) => y.isNotEmpty).toSet().toList();
      final sections = timetable.map((e) => e.section).where((s) => s.isNotEmpty).toSet().toList();

      // Get active session
      final activeSession = sessions.where((s) => s.status == 'active').firstOrNull;

      return TeacherWorkload(
        teacher: teacher,
        subjects: subjects,
        years: years,
        sections: sections,
        weeklyTimetable: timetable,
        currentPeriod: currentPeriod,
        nextPeriod: nextPeriod,
        totalWorkingHours: totalHours,
        assignedZones: zones,
        activeSession: activeSession,
        todayTimetable: todayEntries,
      );
    } catch (e) {
      _logger.e('Error getting teacher workload: $e');
      return TeacherWorkload.empty();
    }
  }

  /// Get teacher's today's schedule with current/next class info
  Future<Map<String, dynamic>> getTeacherTodaySchedule(String teacherId) async {
    final workload = await getTeacherWorkload(teacherId);
    return {
      'currentClass': workload.currentPeriod,
      'nextClass': workload.nextPeriod,
      'todayTimetable': workload.todayTimetable,
      'totalWorkingHours': workload.totalWorkingHours,
      'activeSession': workload.activeSession,
    };
  }
}

/// Teacher Workload data model
class TeacherWorkload {
  final User? teacher;
  final List<String> subjects;
  final List<String> years;
  final List<String> sections;
  final List<TimetableEntry> weeklyTimetable;
  final TimetableEntry? currentPeriod;
  final TimetableEntry? nextPeriod;
  final double totalWorkingHours;
  final List<Zone> assignedZones;
  final Session? activeSession;
  final List<TimetableEntry> todayTimetable;

  const TeacherWorkload({
    this.teacher,
    required this.subjects,
    required this.years,
    required this.sections,
    required this.weeklyTimetable,
    this.currentPeriod,
    this.nextPeriod,
    required this.totalWorkingHours,
    required this.assignedZones,
    this.activeSession,
    required this.todayTimetable,
  });

  factory TeacherWorkload.empty() => const TeacherWorkload(
    subjects: [],
    years: [],
    sections: [],
    weeklyTimetable: [],
    totalWorkingHours: 0,
    assignedZones: [],
    todayTimetable: [],
  );
}