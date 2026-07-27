import 'dart:async';
import 'package:logger/logger.dart';
import 'firebase_service.dart';

/// Translates BLEService's `onZoneFound` / `onZoneLost` callbacks into the
/// real `attendance_logs/{sessionId}_{studentId}` presence data that
/// `finalizeSessionAttendance` (Cloud Function) reads at end-of-session.
///
/// WHY THIS EXISTS AS ITS OWN SERVICE
/// -----------------------------------
/// BLEService's job is purely to advertise/scan and report zone matches —
/// it should not know about Firestore or attendance business rules (single
/// responsibility). AttendanceComputationService's job is to *read* and
/// summarize attendance for the UI, not to *write* live presence data.
/// Neither was the right place for this, so it lives in its own reusable
/// service that any screen can wire up (currently intended for the student
/// dashboard/scanning screen).
///
/// This is a best-effort, client-side approximation: it emits a heartbeat
/// once a minute while BLE reports the student in-range, and records the
/// length of any gap when the signal is lost and later regained. It is
/// intentionally *not* the source of truth for present/absent — the Cloud
/// Function is — this only supplies the raw connection data.
class PresenceTrackerService {
  static final PresenceTrackerService _instance = PresenceTrackerService._internal();
  factory PresenceTrackerService() => _instance;
  PresenceTrackerService._internal();

  static const Duration _heartbeatInterval = Duration(minutes: 1);

  final Logger _logger = Logger();
  final FirebaseService _firebaseService = FirebaseService();

  Timer? _heartbeatTimer;
  DateTime? _disconnectedAt;
  bool _hasConnectedThisSession = false;
  String? _activeSessionId;
  String? _activeStudentId;

  /// Call when BLEService reports the configured zone/session is in range.
  Future<void> onZoneFound({required String sessionId, required String studentId}) async {
    if (_activeSessionId != sessionId) {
      // Tracking a different session than before (e.g. period changed) — reset.
      _stopHeartbeat();
      _activeSessionId = sessionId;
      _activeStudentId = studentId;
      _hasConnectedThisSession = false;
      _disconnectedAt = null;
    }

    if (_disconnectedAt != null) {
      final gapMinutes = DateTime.now().difference(_disconnectedAt!).inMinutes;
      _disconnectedAt = null;
      if (gapMinutes > 0) {
        await _firebaseService.recordPresenceDisconnect(
          sessionId: sessionId,
          studentId: studentId,
          disconnectMinutes: gapMinutes,
        );
      }
    }

    if (!_hasConnectedThisSession) {
      _hasConnectedThisSession = true;
      await _firebaseService.recordPresenceConnect(sessionId: sessionId, studentId: studentId);
      _logger.i('PresenceTracker: first connect for session $sessionId');
    }

    _startHeartbeat();
  }

  /// Call when BLEService reports the zone signal was lost.
  void onZoneLost({required String sessionId, required String studentId}) {
    if (_activeSessionId != sessionId) return; // not the session we're tracking
    _disconnectedAt = DateTime.now();
    _stopHeartbeat();
    _logger.i('PresenceTracker: lost signal for session $sessionId');
  }

  void _startHeartbeat() {
    if (_heartbeatTimer != null) return;
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_activeSessionId == null || _activeStudentId == null) return;
      _firebaseService.recordPresenceHeartbeat(
        sessionId: _activeSessionId!,
        studentId: _activeStudentId!,
        connectedMinutesDelta: 1,
      );
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Call when a session ends or the screen disposes.
  void reset() {
    _stopHeartbeat();
    _activeSessionId = null;
    _activeStudentId = null;
    _hasConnectedThisSession = false;
    _disconnectedAt = null;
  }
}
