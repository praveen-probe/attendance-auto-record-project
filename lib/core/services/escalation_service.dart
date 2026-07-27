import 'package:logger/logger.dart';
import '../models/zone.dart';
import '../models/session.dart';
import 'firebase_service.dart';

/// NOTE (architecture): the authoritative escalation cascade now runs
/// server-side as `checkTeacherNoShow` in functions/src/escalation.js,
/// on a 1-minute schedule, independent of whether any app is open. It also
/// persists per-zone/day state so each level is only ever notified once.
///
/// This class is kept for any in-app "time until escalation" style UI that
/// wants a local estimate, but its FCM-sending path must stay a TODO/no-op —
/// implementing it here would double-send every escalation notification
/// alongside the Cloud Function.
class EscalationService {
  static final EscalationService _instance = EscalationService._internal();
  factory EscalationService() => _instance;
  EscalationService._internal();

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();

  // Business rules for teacher no-show escalation:
  // - No "Start Class" within 5 minutes → notification to assigned teacher
  // - No response within another 5 minutes → escalates to Backup Teacher #1
  // - Continues through backup chain until response or chain exhausted
  // - Full chain exhausted → period flagged "Uncovered"

  Future<void> checkForNoShowEscalations() async {
    try {
      // Get all active zones for current day and time
      final zones = await _firebaseService.getZones().first;
      final now = DateTime.now();
      final currentDay = _getDayOfWeek(now);
      final currentTime = now.hour * 60 + now.minute; // Minutes since midnight

      for (final zone in zones) {
        if (zone.dayOfWeek != currentDay) continue;

        // Parse zone start time
        final zoneStartTime = _parseTimeToMinutes(zone.startTime);
        final timeSinceStart = currentTime - zoneStartTime;

        // Check if class should have started (5 minutes grace period)
        if (timeSinceStart > 5) {
          // Check if there's an active session for this zone
          final sessions = await _firebaseService.getSessionsByZone(zone.zoneId).first;
          final activeSession = sessions.where((s) => s.status == 'active').firstOrNull;

          if (activeSession == null) {
            // No active session - teacher hasn't started class
            await _handleNoShow(zone, timeSinceStart);
          }
        }
      }
    } catch (e) {
      _logger.e('Error checking for no-show escalations: $e');
    }
  }

  Future<void> _handleNoShow(Zone zone, int minutesSinceStart) async {
    // Determine escalation level based on time since scheduled start
    final escalationLevel = (minutesSinceStart ~/ 5); // Each 5 minutes = new level

    if (escalationLevel >= zone.backupTeacherOrder.length + 1) {
      // Chain exhausted - mark as uncovered
      await _markPeriodUncovered(zone);
      _logger.w('Period ${zone.zoneId} marked as UNCOVERED - no teachers responded');
    } else if (escalationLevel == 0) {
      // First level - notify assigned teacher
      await _notifyTeacher(zone.assignedTeacherId, zone, 'assigned');
      _logger.i('Notifying assigned teacher for zone ${zone.zoneId}');
    } else if (escalationLevel <= zone.backupTeacherOrder.length) {
      // Escalate to backup teacher
      final backupIndex = escalationLevel - 1;
      if (backupIndex < zone.backupTeacherOrder.length) {
        final backupTeacherId = zone.backupTeacherOrder[backupIndex];
        await _notifyTeacher(backupTeacherId, zone, 'backup_$backupIndex');
        _logger.i('Escalating zone ${zone.zoneId} to backup teacher #$backupIndex');
      }
    }
  }

  Future<void> _notifyTeacher(
    String teacherId,
    Zone zone,
    String notificationType,
  ) async {
    // This would send a push notification via FCM
    // For now, we'll log it and could store in Firestore for tracking
    _logger.i('Notification sent to teacher $teacherId for zone ${zone.zoneId} (type: $notificationType)');
    
    // TODO: Implement FCM notification
    // await _sendFCMNotification(teacherId, {
    //   'title': 'Class Not Started',
    //   'body': 'Please start class for ${zone.section} - Period ${zone.periodNo}',
    //   'zoneId': zone.zoneId,
    //   'notificationType': notificationType,
    // });
  }

  Future<void> _markPeriodUncovered(Zone zone) async {
    // Create a session with "uncovered" status
    final session = Session(
      sessionId: DateTime.now().millisecondsSinceEpoch.toString(),
      zoneId: zone.zoneId,
      date: DateTime.now().toIso8601String().split('T')[0],
      status: 'uncovered',
      startedAt: DateTime.now(),
    );

    await _firebaseService.createSession(session);
  }

  String _getDayOfWeek(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  int _parseTimeToMinutes(String timeString) {
    // Parse "HH:MM" format to minutes since midnight
    final parts = timeString.split(':');
    final hours = int.parse(parts[0]);
    final minutes = int.parse(parts[1]);
    return hours * 60 + minutes;
  }

  // Start periodic checking for no-show escalations
  void startEscalationMonitoring() {
    // This would typically be called from a background service or timer
    // For now, it's a placeholder
    _logger.i('Escalation monitoring started');
  }

  void stopEscalationMonitoring() {
    _logger.i('Escalation monitoring stopped');
  }
}
