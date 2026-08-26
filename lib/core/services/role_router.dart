import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/auth_notifier.dart';
import '../../features/auth/login_screen.dart';
import '../../features/student/student_dashboard.dart';
import '../../features/student/student_settings_screen.dart';
import '../../features/student/od_request_screen.dart';
import '../../features/student/attendance_history_screen.dart';
import '../../features/teacher/teacher_dashboard.dart';
import '../../features/teacher/teacher_settings_screen.dart';
import '../../features/teacher/od_approval_screen.dart';
import '../../features/teacher/session_screen.dart';
import '../../features/teacher/teacher_roster_screen.dart';
import '../../features/teacher/teacher_reports_screen.dart';
import '../../features/admin/admin_dashboard.dart';
import '../../features/admin/admin_settings_screen.dart';
import '../../features/admin/user_management_screen.dart';
import '../../features/admin/department_management_screen.dart';
import '../../features/admin/academic_structure_screen.dart';
import '../../features/admin/timetable_management_screen.dart';
import '../../features/admin/subject_management_screen.dart';
import '../../features/admin/analytics_screen.dart';
import '../../features/admin/reports_screen.dart';
import '../../features/admin/audit_logs_screen.dart';
import '../../features/admin/global_search_screen.dart';
import '../../features/zone/zone_screen.dart';
import '../../features/notifications/notification_center_screen.dart';
import '../../features/profile/profile_screen.dart';

/// Single source of truth for role-based navigation (Day 2 Task 6).
///
/// The router redirects automatically based on `AuthState.status`/
/// `AuthState.role` — no screen ever calls `context.go('/student')` etc.
/// directly after login. This is what makes routing "automatic": one place
/// decides where the user ends up, driven entirely by auth/profile state.
///
/// IMPORTANT: The router is created ONCE (not re-created on every auth state
/// change). The redirect callback reads the current auth state dynamically
/// via `ref.read(authProvider)`. Re-creating the GoRouter on every state
/// change (the previous `ref.watch` approach) caused sign-in to appear
/// broken: the router would be torn down and rebuilt mid-navigation, losing
/// the redirect that should have taken the user to their dashboard.
final roleRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      // Read the CURRENT auth state dynamically instead of watching it.
      // This keeps the router instance stable across auth transitions.
      final authState = ref.read(authProvider);
      final onLoginPage = state.matchedLocation == '/login';

      switch (authState.status) {
        case AuthStatus.unknown:
        case AuthStatus.unauthenticated:
        case AuthStatus.authenticating:
        case AuthStatus.loadingProfile:
        case AuthStatus.error:
          // Not yet in a fully authenticated state: keep the user on
          // /login (where the loading spinner / error message is shown)
          // rather than letting them sit on a protected route.
          return onLoginPage ? null : '/login';

        case AuthStatus.authenticated:
          final dashboardPath = _dashboardPathForRole(authState.role);
          if (dashboardPath == null) return null; // unknown role, nothing to redirect to
          // Only force a redirect away from /login — once the user is
          // inside their dashboard's own routes (e.g. /student/history),
          // don't fight their in-app navigation.
          return onLoginPage ? dashboardPath : null;
      }
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/student',
        builder: (BuildContext context, GoRouterState state) => const StudentDashboard(),
        routes: [
          GoRoute(
            path: 'od-request',
            builder: (BuildContext context, GoRouterState state) => const ODRequestScreen(),
          ),
          GoRoute(
            path: 'history',
            builder: (BuildContext context, GoRouterState state) => const AttendanceHistoryScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (BuildContext context, GoRouterState state) => const StudentSettingsScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (BuildContext context, GoRouterState state) => const NotificationCenterScreen(),
          ),
          GoRoute(
            path: 'profile',
            builder: (BuildContext context, GoRouterState state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/teacher',
        builder: (BuildContext context, GoRouterState state) => const TeacherDashboard(),
        routes: [
          GoRoute(
            path: 'od-approvals',
            builder: (BuildContext context, GoRouterState state) => const ODApprovalScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (BuildContext context, GoRouterState state) => const TeacherSettingsScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (BuildContext context, GoRouterState state) => const NotificationCenterScreen(),
          ),
          GoRoute(
            path: 'profile',
            builder: (BuildContext context, GoRouterState state) => const ProfileScreen(),
          ),
          GoRoute(
            path: 'session/:zoneId',
            builder: (BuildContext context, GoRouterState state) {
              final zoneId = state.pathParameters['zoneId'] ?? '';
              return SessionScreen(zoneId: zoneId);
            },
          ),
          GoRoute(
            path: 'rosters',
            builder: (BuildContext context, GoRouterState state) => const TeacherRosterScreen(),
          ),
          GoRoute(
            path: 'reports',
            builder: (BuildContext context, GoRouterState state) => const TeacherReportsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/admin',
        builder: (BuildContext context, GoRouterState state) => const AdminDashboard(),
        routes: [
          GoRoute(
            path: 'settings',
            builder: (BuildContext context, GoRouterState state) => const AdminSettingsScreen(),
          ),
          GoRoute(
            path: 'users',
            builder: (BuildContext context, GoRouterState state) => const UserManagementScreen(),
          ),
          GoRoute(
            path: 'departments',
            builder: (BuildContext context, GoRouterState state) => const DepartmentManagementScreen(),
          ),
          GoRoute(
            path: 'academic-structure',
            builder: (BuildContext context, GoRouterState state) => const AcademicStructureScreen(),
          ),
          GoRoute(
            path: 'timetable',
            builder: (BuildContext context, GoRouterState state) => const TimetableManagementScreen(),
          ),
          GoRoute(
            path: 'subjects',
            builder: (BuildContext context, GoRouterState state) => const SubjectManagementScreen(),
          ),
          GoRoute(
            path: 'analytics',
            builder: (BuildContext context, GoRouterState state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: 'reports',
            builder: (BuildContext context, GoRouterState state) => const ReportsScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (BuildContext context, GoRouterState state) => const NotificationCenterScreen(),
          ),
          GoRoute(
            path: 'profile',
            builder: (BuildContext context, GoRouterState state) => const ProfileScreen(),
          ),
          GoRoute(
            path: 'audit-logs',
            builder: (BuildContext context, GoRouterState state) => const AuditLogsScreen(),
          ),
          GoRoute(
            path: 'search',
            builder: (BuildContext context, GoRouterState state) => const GlobalSearchScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/zones',
        builder: (BuildContext context, GoRouterState state) => const ZoneScreen(),
      ),
    ],
  );

  // Re-run the redirect whenever the auth state changes. Without this,
  // GoRouter never re-evaluates `redirect` after signInWithRole() flips
  // AuthState to authenticated (the redirect only fires on navigation
  // events), leaving the user stuck on /login even though sign-in
  // succeeded.
  ref.listen<AuthState>(authProvider, (previous, next) {
    router.refresh();
  });

  return router;
});

String? _dashboardPathForRole(String? role) {
  switch (role) {
    case 'student':
      return '/student';
    case 'teacher':
      return '/teacher';
    case 'admin':
      return '/admin';
    default:
      return null;
  }
}