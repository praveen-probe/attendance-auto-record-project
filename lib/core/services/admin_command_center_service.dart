import 'package:logger/logger.dart';
import 'firebase_service.dart';

/// Real-Time Admin Command Center Service
///
/// Provides live data for the admin dashboard:
/// - Total Students
/// - Total Teachers
/// - Total Active Classes
/// - Teachers Currently Taking Class
/// - Teachers Free
/// - Students Present
/// - Students Absent
/// - Active BLE Sessions
/// - Pending OD Requests
/// - Real-Time Classroom Table
class AdminCommandCenterService {
  static final AdminCommandCenterService _instance = AdminCommandCenterService._internal();
  factory AdminCommandCenterService() => _instance;
  AdminCommandCenterService._internal();

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();

  /// Get real-time admin dashboard stats
  Future<AdminDashboardStats> getDashboardStats() async {
    try {
      final users = await _firebaseService.getAllUsers();
      final students = users.where((u) => u.role == 'student').toList();
      final teachers = users.where((u) => u.role == 'teacher').toList();

      final activeSessions = await _firebaseService.getActiveSessions().first;
      final allSessions = await _firebaseService.getAllSessions().first;
      final zones = await _firebaseService.getZones().first;

      // Count students present/absent from active sessions
      int studentsPresent = 0;
      int studentsAbsent = 0;

      for (final session in activeSessions) {
        final logs = await _firebaseService.getAttendanceLogsBySession(session.sessionId).first;
        studentsPresent += logs.where((l) => l.status == 'present').length;
        studentsAbsent += logs.where((l) => l.status == 'absent').length;
      }

      // Teachers currently taking class (have active sessions)
      final activeTeacherIds = activeSessions.map((s) => s.teacherId).where((t) => t != null).toSet();
      final teachersTakingClass = teachers.where((t) => 
          activeTeacherIds.contains(t.teacherId) || activeTeacherIds.contains(t.uid)).length;
      final teachersFree = teachers.length - teachersTakingClass;

      // Pending OD requests
      final odRequests = await _firebaseService.getODRequestsByTeacher('all').first;
      final pendingOD = odRequests.where((r) => r.status == 'pending').length;

      return AdminDashboardStats(
        totalStudents: students.length,
        totalTeachers: teachers.length,
        totalActiveClasses: activeSessions.length,
        teachersTakingClass: teachersTakingClass,
        teachersFree: teachersFree,
        studentsPresent: studentsPresent,
        studentsAbsent: studentsAbsent,
        activeBLESessions: activeSessions.length,
        pendingODRequests: pendingOD,
        totalZones: zones.length,
        totalSessions: allSessions.length,
      );
    } catch (e) {
      _logger.e('Error getting dashboard stats: $e');
      return AdminDashboardStats.empty();
    }
  }

  /// Get real-time classroom table data
  Future<List<ClassroomStatus>> getClassroomStatuses() async {
    try {
      final activeSessions = await _firebaseService.getActiveSessions().first;
      final zones = await _firebaseService.getZones().first;
      final users = await _firebaseService.getAllUsers();

      final statuses = <ClassroomStatus>[];

      for (final session in activeSessions) {
        final zone = zones.where((z) => z.zoneId == session.zoneId).firstOrNull;
        if (zone == null) continue;

        final teacher = users.where((u) => 
            u.teacherId == session.teacherId || u.uid == session.teacherId).firstOrNull;

        final logs = await _firebaseService.getAttendanceLogsBySession(session.sessionId).first;
        final present = logs.where((l) => l.status == 'present').length;
        final absent = logs.where((l) => l.status == 'absent').length;
        final total = present + absent;
        final attendancePct = total > 0 ? (present / total * 100) : 0.0;

        statuses.add(ClassroomStatus(
          sessionId: session.sessionId,
          zoneId: session.zoneId,
          room: zone.section,
          department: zone.department ?? 'N/A',
          year: zone.year ?? 'N/A',
          section: zone.section,
          subject: session.subject ?? zone.subject ?? 'N/A',
          teacherName: teacher?.name ?? zone.teacherName ?? 'N/A',
          currentPeriod: zone.periodNo,
          studentsPresent: present,
          studentsAbsent: absent,
          attendancePercentage: attendancePct,
          sessionStatus: session.status,
          connectionStatus: 'active',
        ));
      }

      return statuses;
    } catch (e) {
      _logger.e('Error getting classroom statuses: $e');
      return [];
    }
  }
}

/// Admin Dashboard Stats model
class AdminDashboardStats {
  final int totalStudents;
  final int totalTeachers;
  final int totalActiveClasses;
  final int teachersTakingClass;
  final int teachersFree;
  final int studentsPresent;
  final int studentsAbsent;
  final int activeBLESessions;
  final int pendingODRequests;
  final int totalZones;
  final int totalSessions;

  const AdminDashboardStats({
    required this.totalStudents,
    required this.totalTeachers,
    required this.totalActiveClasses,
    required this.teachersTakingClass,
    required this.teachersFree,
    required this.studentsPresent,
    required this.studentsAbsent,
    required this.activeBLESessions,
    required this.pendingODRequests,
    required this.totalZones,
    required this.totalSessions,
  });

  factory AdminDashboardStats.empty() => const AdminDashboardStats(
    totalStudents: 0,
    totalTeachers: 0,
    totalActiveClasses: 0,
    teachersTakingClass: 0,
    teachersFree: 0,
    studentsPresent: 0,
    studentsAbsent: 0,
    activeBLESessions: 0,
    pendingODRequests: 0,
    totalZones: 0,
    totalSessions: 0,
  );
}

/// Classroom Status model for real-time table
class ClassroomStatus {
  final String sessionId;
  final String zoneId;
  final String room;
  final String department;
  final String year;
  final String section;
  final String subject;
  final String teacherName;
  final int currentPeriod;
  final int studentsPresent;
  final int studentsAbsent;
  final double attendancePercentage;
  final String sessionStatus;
  final String connectionStatus;

  const ClassroomStatus({
    required this.sessionId,
    required this.zoneId,
    required this.room,
    required this.department,
    required this.year,
    required this.section,
    required this.subject,
    required this.teacherName,
    required this.currentPeriod,
    required this.studentsPresent,
    required this.studentsAbsent,
    required this.attendancePercentage,
    required this.sessionStatus,
    required this.connectionStatus,
  });
}