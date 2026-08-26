import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/zone.dart';
import '../models/session.dart';
import '../models/attendance_log.dart';
import '../models/od_request.dart';
import '../models/department.dart';
import '../models/academic_structure.dart';
import '../models/timetable_entry.dart';
import '../models/app_notification.dart';
import '../models/subject.dart';
import '../models/classroom.dart';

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

  /// Returns the current authenticated user's UID, or null if not signed in.
  String? getCurrentUid() {
    return _auth.currentUser?.uid;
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

  // ─── User Management (Phase 1) ──────────────────────────────────────────

  Future<void> updateUser(User user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toJson());
    } catch (e) {
      throw Exception('Error updating user: ${e.toString()}');
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).delete();
    } catch (e) {
      throw Exception('Error deleting user: ${e.toString()}');
    }
  }

  Future<void> setUserStatus(String userId, String status) async {
    try {
      await _firestore.collection('users').doc(userId).set(
        {'status': status},
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Error updating user status: ${e.toString()}');
    }
  }

  Stream<List<User>> getUsersStream({
    String? roleFilter,
    String? departmentFilter,
    String? statusFilter,
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) {
    Query query = _firestore.collection('users').limit(limit);
    if (roleFilter != null && roleFilter != 'all') {
      query = query.where('role', isEqualTo: roleFilter);
    }
    if (departmentFilter != null && departmentFilter != 'all') {
      query = query.where('department', isEqualTo: departmentFilter);
    }
    if (statusFilter != null && statusFilter != 'all') {
      query = query.where('status', isEqualTo: statusFilter);
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => User.fromJson(doc.data() as Map<String, dynamic>))
        .toList());
  }

  Stream<List<User>> getAllUsersStream() {
    return _firestore.collection('users').snapshots().map((snapshot) => snapshot.docs
        .map((doc) => User.fromJson(doc.data()))
        .toList());
  }

  // ─── Department CRUD (Phase 2) ───────────────────────────────────────────

  Future<void> createDepartment(Department department) async {
    try {
      final ref = _firestore.collection('departments').doc();
      await ref.set(department.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating department: ${e.toString()}');
    }
  }

  Future<List<Department>> getDepartments() async {
    try {
      final snapshot = await _firestore.collection('departments').get();
      return snapshot.docs.map((doc) => Department.fromJson(doc.data())).toList();
    } catch (e) {
      throw Exception('Error getting departments: ${e.toString()}');
    }
  }

  Stream<List<Department>> getDepartmentsStream() {
    return _firestore
        .collection('departments')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Department.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateDepartment(Department department) async {
    try {
      await _firestore.collection('departments').doc(department.id).update(department.toJson());
    } catch (e) {
      throw Exception('Error updating department: ${e.toString()}');
    }
  }

  Future<void> deleteDepartment(String id) async {
    try {
      await _firestore.collection('departments').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting department: ${e.toString()}');
    }
  }

  // ─── Academic Structure CRUD (Phase 3) ──────────────────────────────────

  Future<void> createAcademicYear(AcademicYear year) async {
    try {
      final ref = _firestore.collection('academic_years').doc();
      await ref.set(year.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating academic year: ${e.toString()}');
    }
  }

  Stream<List<AcademicYear>> getAcademicYears() {
    return _firestore
        .collection('academic_years')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AcademicYear.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateAcademicYear(AcademicYear year) async {
    try {
      await _firestore.collection('academic_years').doc(year.id).update(year.toJson());
    } catch (e) {
      throw Exception('Error updating academic year: ${e.toString()}');
    }
  }

  Future<void> deleteAcademicYear(String id) async {
    try {
      await _firestore.collection('academic_years').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting academic year: ${e.toString()}');
    }
  }

  Future<void> createSemester(Semester semester) async {
    try {
      final ref = _firestore.collection('semesters').doc();
      await ref.set(semester.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating semester: ${e.toString()}');
    }
  }

  Stream<List<Semester>> getSemesters() {
    return _firestore
        .collection('semesters')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Semester.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateSemester(Semester semester) async {
    try {
      await _firestore.collection('semesters').doc(semester.id).update(semester.toJson());
    } catch (e) {
      throw Exception('Error updating semester: ${e.toString()}');
    }
  }

  Future<void> deleteSemester(String id) async {
    try {
      await _firestore.collection('semesters').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting semester: ${e.toString()}');
    }
  }

  Future<void> createSection(Section section) async {
    try {
      final ref = _firestore.collection('sections').doc();
      await ref.set(section.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating section: ${e.toString()}');
    }
  }

  Stream<List<Section>> getSections() {
    return _firestore
        .collection('sections')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Section.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateSection(Section section) async {
    try {
      await _firestore.collection('sections').doc(section.id).update(section.toJson());
    } catch (e) {
      throw Exception('Error updating section: ${e.toString()}');
    }
  }

  Future<void> deleteSection(String id) async {
    try {
      await _firestore.collection('sections').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting section: ${e.toString()}');
    }
  }

  // ─── Timetable CRUD (Phase 4) ────────────────────────────────────────────

  Future<void> createTimetableEntry(TimetableEntry entry) async {
    try {
      final ref = _firestore.collection('timetable').doc();
      await ref.set(entry.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating timetable entry: ${e.toString()}');
    }
  }

  Future<void> createTimetableEntries(List<TimetableEntry> entries) async {
    try {
      final batch = _firestore.batch();
      for (final entry in entries) {
        final ref = _firestore.collection('timetable').doc();
        batch.set(ref, entry.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Error creating timetable entries: ${e.toString()}');
    }
  }

  Stream<List<TimetableEntry>> getTimetableEntries({
    String? department,
    String? year,
    String? section,
    String? dayOfWeek,
  }) {
    Query query = _firestore.collection('timetable');
    if (department != null) query = query.where('department', isEqualTo: department);
    if (year != null) query = query.where('year', isEqualTo: year);
    if (section != null) query = query.where('section', isEqualTo: section);
    if (dayOfWeek != null) query = query.where('dayOfWeek', isEqualTo: dayOfWeek);
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => TimetableEntry.fromJson(doc.data() as Map<String, dynamic>))
        .toList());
  }

  Future<void> updateTimetableEntry(TimetableEntry entry) async {
    try {
      await _firestore.collection('timetable').doc(entry.id).update(entry.toJson());
    } catch (e) {
      throw Exception('Error updating timetable entry: ${e.toString()}');
    }
  }

  Future<void> deleteTimetableEntry(String id) async {
    try {
      await _firestore.collection('timetable').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting timetable entry: ${e.toString()}');
    }
  }

  // ─── Notification CRUD (Phase 9) ─────────────────────────────────────────

  Future<void> createNotification(AppNotification notification) async {
    try {
      final ref = _firestore.collection('notifications').doc();
      await ref.set(notification.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating notification: ${e.toString()}');
    }
  }

  Stream<List<AppNotification>> getNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromJson(doc.data()))
            .toList());
  }

  Stream<int> getUnreadNotificationCount(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).set(
        {'read': true},
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Error marking notification read: ${e.toString()}');
    }
  }

  Future<void> markAllNotificationsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .get();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Error marking all notifications read: ${e.toString()}');
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      throw Exception('Error deleting notification: ${e.toString()}');
    }
  }

  // ─── Attendance Queries (Phase 7) ────────────────────────────────────────

  Stream<List<AttendanceLog>> getAttendanceLogsByStudentAll(String studentId) {
    return _firestore
        .collection('attendance_logs')
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceLog.fromJson(doc.data()))
            .toList());
  }

  Stream<List<Session>> getSessionsByTeacher(String teacherId) {
    return _firestore
        .collection('sessions')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  Stream<List<Session>> getAllSessions() {
    return _firestore
        .collection('sessions')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  // ─── Zone enable/disable (Phase 5) ───────────────────────────────────────

  Future<void> setZoneEnabled(String zoneId, bool enabled) async {
    try {
      await _firestore.collection('zones').doc(zoneId).set(
        {'enabled': enabled},
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Error updating zone status: ${e.toString()}');
    }
  }

  // ─── Subject CRUD (Phase 1) ──────────────────────────────────────────────

  Future<void> createSubject(Subject subject) async {
    try {
      final ref = _firestore.collection('subjects').doc();
      await ref.set(subject.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating subject: ${e.toString()}');
    }
  }

  Stream<List<Subject>> getSubjects({
    String? department,
    String? year,
  }) {
    Query query = _firestore.collection('subjects');
    if (department != null) query = query.where('department', isEqualTo: department);
    if (year != null) query = query.where('year', isEqualTo: year);
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => Subject.fromJson(doc.data() as Map<String, dynamic>))
        .toList());
  }

  Future<void> updateSubject(Subject subject) async {
    try {
      await _firestore.collection('subjects').doc(subject.id).update(subject.toJson());
    } catch (e) {
      throw Exception('Error updating subject: ${e.toString()}');
    }
  }

  Future<void> deleteSubject(String id) async {
    try {
      await _firestore.collection('subjects').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting subject: ${e.toString()}');
    }
  }

  // ─── Classroom CRUD (Phase 1) ────────────────────────────────────────────

  Future<void> createClassroom(Classroom classroom) async {
    try {
      final ref = _firestore.collection('classrooms').doc();
      await ref.set(classroom.copyWith(id: ref.id, createdAt: DateTime.now()).toJson());
    } catch (e) {
      throw Exception('Error creating classroom: ${e.toString()}');
    }
  }

  Stream<List<Classroom>> getClassrooms() {
    return _firestore
        .collection('classrooms')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Classroom.fromJson(doc.data()))
            .toList());
  }

  Future<void> updateClassroom(Classroom classroom) async {
    try {
      await _firestore.collection('classrooms').doc(classroom.id).update(classroom.toJson());
    } catch (e) {
      throw Exception('Error updating classroom: ${e.toString()}');
    }
  }

  Future<void> deleteClassroom(String id) async {
    try {
      await _firestore.collection('classrooms').doc(id).delete();
    } catch (e) {
      throw Exception('Error deleting classroom: ${e.toString()}');
    }
  }

  // ─── Live Session Queries (Phase 16) ─────────────────────────────────────

  Stream<List<Session>> getActiveSessions() {
    return _firestore
        .collection('sessions')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  Stream<List<Session>> getSessionsByTeacherAndDate(String teacherId, String date) {
    return _firestore
        .collection('sessions')
        .where('teacherId', isEqualTo: teacherId)
        .where('date', isEqualTo: date)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Session.fromJson(doc.data()))
            .toList());
  }

  // ─── Teacher Workload (Phase 15) ─────────────────────────────────────────

  Stream<List<TimetableEntry>> getTimetableByTeacher(String teacherId) {
    return _firestore
        .collection('timetable')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TimetableEntry.fromJson(doc.data()))
            .toList());
  }

  Stream<List<Zone>> getZonesByTeacher(String teacherId) {
    return _firestore
        .collection('zones')
        .where('assignedTeacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Zone.fromJson(doc.data()))
            .toList());
  }

  // ─── Attendance Override (Phase 6) ───────────────────────────────────────

  Future<void> overrideAttendance({
    required String sessionId,
    required String studentId,
    required String status,
    required String overriddenBy,
    String? reason,
  }) async {
    try {
      final docId = '${sessionId}_$studentId';
      await _firestore.collection('attendance_logs').doc(docId).set({
        'status': status,
        'isOverridden': true,
        'overriddenBy': overriddenBy,
        'overrideReason': reason,
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Error overriding attendance: ${e.toString()}');
    }
  }

  // ─── Announcements (Phase 9) ─────────────────────────────────────────────

  Future<void> createAnnouncement({
    required String title,
    required String message,
    required String createdBy,
    List<String>? targetRoles,
    List<String>? targetDepartments,
  }) async {
    try {
      final ref = _firestore.collection('announcements').doc();
      await ref.set({
        'id': ref.id,
        'title': title,
        'message': message,
        'createdBy': createdBy,
        'targetRoles': targetRoles ?? [],
        'targetDepartments': targetDepartments ?? [],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error creating announcement: ${e.toString()}');
    }
  }

  Stream<List<Map<String, dynamic>>> getAnnouncements() {
    return _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data())
            .toList());
  }
}
