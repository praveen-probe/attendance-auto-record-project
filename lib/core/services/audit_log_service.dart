import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/audit_log.dart';
import '../models/user.dart';

/// AuditLogService - Tracks all important actions across the system.
///
/// Phase 13: Audit Logs. Every registration, login, attendance event,
/// BLE event, zone change, timetable change, OD approval, report export,
/// and admin action is recorded here for accountability and traceability.
class AuditLogService {
  static final AuditLogService _instance = AuditLogService._internal();
  factory AuditLogService() => _instance;
  AuditLogService._internal();

  final _firestore = FirebaseFirestore.instance;

  /// Records an audit log entry.
  ///
  /// [action] - e.g. 'login', 'register', 'attendance_override', 'zone_create'
  /// [actor] - the user performing the action
  /// [targetType] - e.g. 'user', 'zone', 'session', 'timetable', 'report'
  /// [targetId] - the ID of the target entity
  /// [targetName] - human-readable name of the target
  /// [details] - optional free-form details
  Future<void> log({
    required String action,
    required User actor,
    required String targetType,
    required String targetId,
    String? targetName,
    String? details,
  }) async {
    try {
      final ref = _firestore.collection('audit_logs').doc();
      final log = AuditLog(
        id: ref.id,
        action: action,
        actorId: actor.uid,
        actorName: actor.name,
        actorRole: actor.role,
        targetType: targetType,
        targetId: targetId,
        targetName: targetName,
        details: details,
        createdAt: DateTime.now(),
      );
      await ref.set(log.toJson());
    } catch (_) {
      // Audit logging is best-effort; never crash the app if it fails.
    }
  }

  /// Streams audit logs, optionally filtered by action/actor/target.
  Stream<List<AuditLog>> getAuditLogs({
    String? action,
    String? actorId,
    String? targetType,
    int limit = 100,
  }) {
    Query query = _firestore.collection('audit_logs').orderBy('createdAt', descending: true).limit(limit);
    if (action != null && action.isNotEmpty) {
      query = query.where('action', isEqualTo: action);
    }
    if (actorId != null && actorId.isNotEmpty) {
      query = query.where('actorId', isEqualTo: actorId);
    }
    if (targetType != null && targetType.isNotEmpty) {
      query = query.where('targetType', isEqualTo: targetType);
    }
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => AuditLog.fromJson(doc.data() as Map<String, dynamic>))
        .toList());
  }

  /// Streams audit logs for a date range.
  Stream<List<AuditLog>> getAuditLogsByDateRange(
    DateTime start,
    DateTime end, {
    int limit = 100,
  }) {
    return _firestore
        .collection('audit_logs')
        .where('createdAt', isGreaterThanOrEqualTo: start)
        .where('createdAt', isLessThanOrEqualTo: end)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AuditLog.fromJson(doc.data()))
            .toList());
  }
}
