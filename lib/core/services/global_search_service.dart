import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';
import '../models/department.dart';
import '../models/subject.dart';
import '../models/zone.dart';
import '../models/session.dart';
import '../models/academic_structure.dart';
import '../models/classroom.dart';

/// GlobalSearchService - Phase 11: Global Search.
///
/// Searches across students, teachers, departments, sections, subjects,
/// zones, sessions, and reports. Uses Firestore queries with case-insensitive
/// matching via lowercase fields where available, and client-side filtering
/// for fields that don't support Firestore range queries.
class GlobalSearchService {
  static final GlobalSearchService _instance = GlobalSearchService._internal();
  factory GlobalSearchService() => _instance;
  GlobalSearchService._internal();

  final _firestore = FirebaseFirestore.instance;

  /// Performs a global search across all entity types.
  ///
  /// Returns a [GlobalSearchResults] containing matches grouped by type.
  Future<GlobalSearchResults> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const GlobalSearchResults();

    final results = await Future.wait<Object>([
      _searchUsers(q),
      _searchDepartments(q),
      _searchSubjects(q),
      _searchZones(q),
      _searchSessions(q),
      _searchSections(q),
      _searchClassrooms(q),
    ]);

    return GlobalSearchResults(
      users: (results[0] as List).cast<User>(),
      departments: (results[1] as List).cast<Department>(),
      subjects: (results[2] as List).cast<Subject>(),
      zones: (results[3] as List).cast<Zone>(),
      sessions: (results[4] as List).cast<Session>(),
      sections: (results[5] as List).cast<Section>(),
      classrooms: (results[6] as List).cast<Classroom>(),
    );
  }

  Future<List<User>> _searchUsers(String q) async {
    try {
      final snapshot = await _firestore.collection('users').limit(200).get();
      return snapshot.docs
          .map((doc) => User.fromJson(doc.data()))
          .where((u) =>
              u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              (u.rollNo ?? '').toLowerCase().contains(q) ||
              (u.rollNumber ?? '').toLowerCase().contains(q) ||
              (u.employeeId ?? '').toLowerCase().contains(q) ||
              (u.teacherId ?? '').toLowerCase().contains(q) ||
              (u.department ?? '').toLowerCase().contains(q) ||
              (u.section ?? '').toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Department>> _searchDepartments(String q) async {
    try {
      final snapshot = await _firestore.collection('departments').limit(100).get();
      return snapshot.docs
          .map((doc) => Department.fromJson(doc.data()))
          .where((d) =>
              d.name.toLowerCase().contains(q) ||
              d.code.toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Subject>> _searchSubjects(String q) async {
    try {
      final snapshot = await _firestore.collection('subjects').limit(100).get();
      return snapshot.docs
          .map((doc) => Subject.fromJson(doc.data()))
          .where((s) =>
              s.name.toLowerCase().contains(q) ||
              s.code.toLowerCase().contains(q) ||
              (s.department ?? '').toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Zone>> _searchZones(String q) async {
    try {
      final snapshot = await _firestore.collection('zones').limit(100).get();
      return snapshot.docs
          .map((doc) => Zone.fromJson(doc.data()))
          .where((z) =>
              z.section.toLowerCase().contains(q) ||
              (z.department ?? '').toLowerCase().contains(q) ||
              (z.subject ?? '').toLowerCase().contains(q) ||
              (z.teacherName ?? '').toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Session>> _searchSessions(String q) async {
    try {
      final snapshot = await _firestore.collection('sessions').limit(100).get();
      return snapshot.docs
          .map((doc) => Session.fromJson(doc.data()))
          .where((s) =>
              (s.subject ?? '').toLowerCase().contains(q) ||
              (s.section ?? '').toLowerCase().contains(q) ||
              (s.department ?? '').toLowerCase().contains(q) ||
              s.date.contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Section>> _searchSections(String q) async {
    try {
      final snapshot = await _firestore.collection('sections').limit(100).get();
      return snapshot.docs
          .map((doc) => Section.fromJson(doc.data()))
          .where((s) =>
              s.label.toLowerCase().contains(q) ||
              (s.department ?? '').toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Classroom>> _searchClassrooms(String q) async {
    try {
      final snapshot = await _firestore.collection('classrooms').limit(100).get();
      return snapshot.docs
          .map((doc) => Classroom.fromJson(doc.data()))
          .where((c) =>
              c.name.toLowerCase().contains(q) ||
              c.code.toLowerCase().contains(q) ||
              (c.building ?? '').toLowerCase().contains(q))
          .take(20)
          .toList();
    } catch (_) {
      return [];
    }
  }
}

/// Results of a global search, grouped by entity type.
class GlobalSearchResults {
  final List<User> users;
  final List<Department> departments;
  final List<Subject> subjects;
  final List<Zone> zones;
  final List<Session> sessions;
  final List<Section> sections;
  final List<Classroom> classrooms;

  const GlobalSearchResults({
    this.users = const [],
    this.departments = const [],
    this.subjects = const [],
    this.zones = const [],
    this.sessions = const [],
    this.sections = const [],
    this.classrooms = const [],
  });

  int get totalCount =>
      users.length +
      departments.length +
      subjects.length +
      zones.length +
      sessions.length +
      sections.length +
      classrooms.length;

  bool get isEmpty => totalCount == 0;
}