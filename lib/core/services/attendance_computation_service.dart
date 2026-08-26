import 'package:logger/logger.dart';
import '../models/attendance_log.dart';
import '../models/session.dart';
import 'firebase_service.dart';

/// NOTE (architecture): the scheduled, authoritative half-day report is
/// generated server-side by generateMorningHalfDayReport /
/// generateAfternoonHalfDayReport in functions/src/reports.js (12:50pm and
/// 3:50pm daily) and written to the `reports` collection — that's what
/// admin/teacher report screens should read for "the record". This service
/// remains for on-demand, client-side estimates (e.g. a student's live
/// subject-wise percentage widget) computed from whatever attendance_logs
/// are visible right now; it does not persist anything and is not the
/// source of truth for official half-day status.
class AttendanceComputationService {
  static final AttendanceComputationService _instance = AttendanceComputationService._internal();
  factory AttendanceComputationService() => _instance;
  AttendanceComputationService._internal();

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();

  // Business rules for half-day computation:
  // Morning block = periods before lunch (typically periods 1-4)
  // Afternoon block = periods after lunch (typically periods 5-6)
  // Present for half-day only if:
  //   - Present in the block's first period by its cutoff time
  //   - Present in >=50% of periods in that block

  Future<Map<String, String>> computeHalfDayAttendance({
    required String studentId,
    required String date,
  }) async {
    try {
      // Get all sessions for the date
      final sessions = await _firebaseService.getSessionsByDate(date).first;
      
      // Split into morning and afternoon blocks
      final morningSessions = sessions.where((s) => _isMorningPeriod(s)).toList();
      final afternoonSessions = sessions.where((s) => _isAfternoonPeriod(s)).toList();

      // Get attendance logs for this student
      final attendanceLogs = await _firebaseService.getAttendanceLogsByStudent(studentId, date).first;

      // Compute morning half-day
      final morningStatus = _computeBlockAttendance(
        sessions: morningSessions,
        attendanceLogs: attendanceLogs,
        blockName: 'Morning',
      );

      // Compute afternoon half-day
      final afternoonStatus = _computeBlockAttendance(
        sessions: afternoonSessions,
        attendanceLogs: attendanceLogs,
        blockName: 'Afternoon',
      );

      return {
        'morning': morningStatus,
        'afternoon': afternoonStatus,
      };
    } catch (e) {
      _logger.e('Error computing half-day attendance: $e');
      return {
        'morning': 'error',
        'afternoon': 'error',
      };
    }
  }

  String _computeBlockAttendance({
    required List<Session> sessions,
    required List<AttendanceLog> attendanceLogs,
    required String blockName,
  }) {
    if (sessions.isEmpty) {
      return 'no_classes'; // No classes in this block
    }

    // Check first period attendance
    final firstPeriod = sessions.reduce((a, b) => 
      a.startedAt.isBefore(b.startedAt) ? a : b
    );
    
    final firstPeriodLog = attendanceLogs.firstWhere(
      (log) => log.sessionId == firstPeriod.sessionId,
      orElse: () => AttendanceLog(
        sessionId: firstPeriod.sessionId,
        studentId: '',
        status: 'absent',
        method: 'MANUAL',
        firstConnectedAt: firstPeriod.startedAt,
        lastSeenAt: firstPeriod.startedAt,
        totalConnectedMinutes: 0,
      ),
    );

    // Check if present in first period by cutoff (10 minutes)
    final firstPeriodCutoff = firstPeriod.startedAt.add(const Duration(minutes: 10));
    final presentInFirstPeriod = 
      firstPeriodLog.status == 'present' && 
      firstPeriodLog.firstConnectedAt.isBefore(firstPeriodCutoff);

    if (!presentInFirstPeriod) {
      return 'absent'; // Not present in first period by cutoff
    }

    // Check >=50% attendance in the block
    final totalPeriods = sessions.length;
    final presentPeriods = attendanceLogs.where((log) => 
      sessions.any((s) => s.sessionId == log.sessionId && log.status == 'present')
    ).length;

    final attendancePercentage = presentPeriods / totalPeriods;
    final metMinimumAttendance = attendancePercentage >= 0.5;

    if (!metMinimumAttendance) {
      return 'absent'; // Didn't attend 50% of periods
    }

    return 'present';
  }

  bool _isMorningPeriod(Session session) {
    // Morning block: periods 1-4 (before lunch)
    // This would be determined by the zone's period number
    // For now, we'll use time-based logic
    final hour = session.startedAt.hour;
    return hour < 13; // Before 1 PM
  }

  bool _isAfternoonPeriod(Session session) {
    // Afternoon block: periods 5-6 (after lunch)
    final hour = session.startedAt.hour;
    return hour >= 13; // 1 PM or later
  }

  // Generate half-day reports at scheduled times
  Future<void> generateMorningHalfDayReport(String date) async {
    _logger.i('Generating morning half-day report for $date');
    // This would:
    // 1. Get all students
    // 2. Compute half-day attendance for each
    // 3. Store the report in Firestore
    // 4. Send notifications if needed
  }

  Future<void> generateAfternoonHalfDayReport(String date) async {
    _logger.i('Generating afternoon half-day report for $date');
    // Similar to morning report
  }

  // Get overall attendance percentage for a student
  Future<double> getOverallAttendancePercentage({
    required String studentId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Get all sessions in the date range
      final sessions = await _firebaseService.getSessionsByDateRange(startDate, endDate).first;
      
      // Get attendance logs for the student
      final attendanceLogs = await _firebaseService.getAttendanceLogsByStudentInDateRange(
        studentId,
        startDate,
        endDate,
      ).first;

      if (sessions.isEmpty) return 0.0;

      final totalPeriods = sessions.length;
      final presentPeriods = attendanceLogs.where((log) => log.status == 'present').length;

      return (presentPeriods / totalPeriods) * 100;
    } catch (e) {
      _logger.e('Error calculating overall attendance: $e');
      return 0.0;
    }
  }

  // Get subject-wise attendance for a student
  Future<Map<String, double>> getSubjectWiseAttendance({
    required String studentId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    // This would group attendance by subject/zone
    // For now, return empty map
    return {};
  }
}
