import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/zone.dart';
import '../models/session.dart';
import '../models/attendance_log.dart';
import '../models/od_request.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final _auth = auth.FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Future<auth.UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } catch (e) {
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<String> getUserRole(String userId) async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        return userDoc.data()?['role'] ?? 'student';
      }
      return 'student';
    } catch (e) {
      throw Exception('Error getting user role: ${e.toString()}');
    }
  }

  Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

  Future<void> createUser(String userId, User user) async {
    try {
      await _firestore.collection('users').doc(userId).set(user.toJson());
    } catch (e) {
      throw Exception('Error creating user: ${e.toString()}');
    }
  }

  Future<User?> getUser(String userId) async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (userDoc.exists) {
        return User.fromJson(userDoc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting user: ${e.toString()}');
    }
  }

  // Zone operations
  Future<void> createZone(Zone zone) async {
    try {
      final zoneRef = _firestore.collection('zones').doc();
      await zoneRef.set(zone.copyWith(zoneId: zoneRef.id).toJson());
    } catch (e) {
      throw Exception('Error creating zone: ${e.toString()}');
    }
  }

  Stream<List<Zone>> getZones() {
    return _firestore
        .collection('zones')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Zone.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateZone(Zone zone) async {
    try {
      await _firestore.collection('zones').doc(zone.zoneId).update(zone.toJson());
    } catch (e) {
      throw Exception('Error updating zone: ${e.toString()}');
    }
  }

  Future<void> deleteZone(String zoneId) async {
    try {
      await _firestore.collection('zones').doc(zoneId).delete();
    } catch (e) {
      throw Exception('Error deleting zone: ${e.toString()}');
    }
  }

  // Session CRUD
  Future<void> createSession(Session session) async {
    try {
      await _firestore.collection('sessions').doc(session.sessionId).set(session.toJson());
    } catch (e) {
      throw Exception('Error creating session: ${e.toString()}');
    }
  }

  Future<Session?> getSession(String sessionId) async {
    try {
      final sessionDoc = await _firestore.collection('sessions').doc(sessionId).get();
      if (sessionDoc.exists) {
        return Session.fromJson(sessionDoc.data()!);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting session: ${e.toString()}');
    }
  }

  Future<void> updateSession(Session session) async {
    try {
      await _firestore.collection('sessions').doc(session.sessionId).update(session.toJson());
    } catch (e) {
      throw Exception('Error updating session: ${e.toString()}');
    }
  }

  Stream<List<Session>> getSessionsByZone(String zoneId) {
    return _firestore
        .collection('sessions')
        .where('zoneId', isEqualTo: zoneId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  // Attendance Log CRUD
  //
  // NOTE: doc ID is always '${sessionId}_${studentId}'. The previous version
  // of createAttendanceLog used an auto-generated ID via .add(), which meant
  // a later updateAttendanceLog('${sessionId}_${studentId}') could never
  // find the document it just created. Fixed here so create/read/update all
  // agree on the same deterministic ID — this is also the ID
  // finalizeSessionAttendance (Cloud Function) reads and writes.
  Future<void> createAttendanceLog(AttendanceLog log) async {
    try {
      await _firestore
          .collection('attendance_logs')
          .doc('${log.sessionId}_${log.studentId}')
          .set(log.toJson());
    } catch (e) {
      throw Exception('Error creating attendance log: ${e.toString()}');
    }
  }

  Future<void> updateAttendanceLog(AttendanceLog log) async {
    try {
      await _firestore
          .collection('attendance_logs')
          .doc('${log.sessionId}_${log.studentId}')
          .set(log.toJson(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Error updating attendance log: ${e.toString()}');
    }
  }

  // --- Live presence pings (written by PresenceTrackerService) ---
  // These are intentionally raw/partial writes (merge: true) rather than
  // full AttendanceLog objects, since they arrive incrementally over the
  // course of a live session, well before a full AttendanceLog is known.
  // `status` is deliberately never set here — only finalizeSessionAttendance
  // (Cloud Function) sets `status`, matching firestore.rules which reject
  // any client write to attendance_logs that includes a `status` field.

  Future<void> recordPresenceConnect({required String sessionId, required String studentId}) async {
    final docId = '${sessionId}_$studentId';
    await _firestore.collection('attendance_logs').doc(docId).set({
      'sessionId': sessionId,
      'studentId': studentId,
      'firstConnectedAt': FieldValue.serverTimestamp(),
      'lastSeenAt': FieldValue.serverTimestamp(),
      'totalConnectedMinutes': 0,
      'longestDisconnectMinutes': 0,
    }, SetOptions(merge: true));
  }

  Future<void> recordPresenceHeartbeat({
    required String sessionId,
    required String studentId,
    required int connectedMinutesDelta,
  }) async {
    final docId = '${sessionId}_$studentId';
    await _firestore.collection('attendance_logs').doc(docId).set({
      'lastSeenAt': FieldValue.serverTimestamp(),
      'totalConnectedMinutes': FieldValue.increment(connectedMinutesDelta),
    }, SetOptions(merge: true));
  }

  Future<void> recordPresenceDisconnect({
    required String sessionId,
    required String studentId,
    required int disconnectMinutes,
  }) async {
    final docId = '${sessionId}_$studentId';
    final docRef = _firestore.collection('attendance_logs').doc(docId);
    await _firestore.runTransaction((txn) async {
      final snap = await txn.get(docRef);
      final currentLongest = (snap.data()?['longestDisconnectMinutes'] as num?)?.toInt() ?? 0;
      if (disconnectMinutes > currentLongest) {
        txn.set(docRef, {'longestDisconnectMinutes': disconnectMinutes}, SetOptions(merge: true));
      }
    });
  }

  // --- FCM token (read by Cloud Functions' notifyUser helper) ---
  Future<void> saveFcmToken(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).set(
        {'fcmToken': token},
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Error saving FCM token: ${e.toString()}');
    }
  }

  Stream<List<AttendanceLog>> getAttendanceLogsBySession(String sessionId) {
    return _firestore
        .collection('attendance_logs')
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceLog.fromJson(doc.data()))
            .toList());
  }

  // OD Request CRUD
  Future<void> createODRequest(ODRequest request) async {
    try {
      await _firestore.collection('od_requests').doc(request.requestId).set(request.toJson());
    } catch (e) {
      throw Exception('Error creating OD request: ${e.toString()}');
    }
  }

  Future<void> updateODRequest(ODRequest request) async {
    try {
      await _firestore.collection('od_requests').doc(request.requestId).update(request.toJson());
    } catch (e) {
      throw Exception('Error updating OD request: ${e.toString()}');
    }
  }

  Stream<List<ODRequest>> getODRequestsByTeacher(String teacherId) {
    return _firestore
        .collection('od_requests')
        .where('approvedBy', isNull: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ODRequest.fromJson(doc.data()))
            .toList());
  }

  Stream<List<ODRequest>> getODRequestsByStudent(String studentId) {
    return _firestore
        .collection('od_requests')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ODRequest.fromJson(doc.data()))
            .toList());
  }

  // Get all users (for admin dashboard)
  Future<List<User>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) => User.fromJson(doc.data())).toList();
    } catch (e) {
      throw Exception('Error getting all users: ${e.toString()}');
    }
  }

  // Additional methods for attendance computation
  Stream<List<Session>> getSessionsByDate(String date) {
    return _firestore
        .collection('sessions')
        .where('date', isEqualTo: date)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  Stream<List<Session>> getSessionsByDateRange(DateTime startDate, DateTime endDate) {
    return _firestore
        .collection('sessions')
        .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String().split('T')[0])
        .where('date', isLessThanOrEqualTo: endDate.toIso8601String().split('T')[0])
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  Stream<List<AttendanceLog>> getAttendanceLogsByStudent(String studentId, String date) {
    return _firestore
        .collection('attendance_logs')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceLog.fromJson(doc.data()))
            .toList());
  }

  Stream<List<AttendanceLog>> getAttendanceLogsByStudentInDateRange(
    String studentId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return _firestore
        .collection('attendance_logs')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceLog.fromJson(doc.data()))
            .toList());
  }
}
