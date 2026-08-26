import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../auth/auth_notifier.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/services/firebase_service.dart';
import '../../core/services/admin_command_center_service.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_compact.dart';

final adminProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final adminStatsProvider = FutureProvider<AdminDashboardStats>((ref) async {
  return AdminCommandCenterService().getDashboardStats();
});

final adminClassroomStatusProvider = FutureProvider<List<ClassroomStatus>>((ref) async {
  return AdminCommandCenterService().getClassroomStatuses();
});

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(adminProfileProvider);
    final statsAsync = ref.watch(adminStatsProvider);
    final classroomStatusAsync = ref.watch(adminClassroomStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Command Center'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.notifications),
            tooltip: 'Notifications',
            onPressed: () => context.push('/admin/notifications'),
          ),
          IconButton(
            icon: const Icon(AppIcons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/admin/settings'),
          ),
          IconButton(
            icon: const Icon(AppIcons.person),
            tooltip: 'Profile',
            onPressed: () => context.push('/admin/profile'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Something went wrong loading your profile.', onRetry: () => ref.invalidate(adminProfileProvider)),
        data: (profile) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminStatsProvider);
              ref.invalidate(adminClassroomStatusProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WelcomeHeader(profile: profile),
                  const SizedBox(height: AppSpacing.lg),
                  _OverviewSection(statsAsync: statsAsync),
                  const SizedBox(height: AppSpacing.xl),
                  _LiveCampusSection(profile: profile, classroomStatusAsync: classroomStatusAsync),
                  const SizedBox(height: AppSpacing.xl),
                  _ManagementSection(),
                  const SizedBox(height: AppSpacing.xl),
                  _ReportsSection(),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final model_user.User? profile;
  const _WelcomeHeader({required this.profile});

  /// Returns the time-of-day greeting. NOTE: always invoke this with
  /// parentheses *inside* a brace-enclosed interpolation ('${_greeting()}').
  /// Writing '$_greeting()' interpolates only the identifier and renders the
  /// literal characters "()" — or worse, the closure's own toString()
  /// ("Closure: () => String from: ...") instead of the greeting text.
  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final rawName = profile?.name.trim() ?? '';
    final name = rawName.isNotEmpty ? rawName.split(' ').first : 'Admin';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_greeting()}, $name',
          style: AppTypography.headlineLarge,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
          style: AppTypography.mutedMedium,
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _SectionLabel({required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.sm),
        Text(title, style: AppTypography.headlineSmall),
      ],
    );
  }
}

class _OverviewSection extends StatelessWidget {
  final AsyncValue<AdminDashboardStats> statsAsync;
  const _OverviewSection({required this.statsAsync});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(title: 'Overview', icon: AppIcons.dashboard, color: AppColors.primary),
        const SizedBox(height: AppSpacing.md),
        statsAsync.when(
          loading: () => const _CompactStatsShimmer(),
          error: (_, __) => _CompactError(onRetry: () {}),
          data: (stats) => ResponsiveGrid(
            mobileColumns: 2,
            tabletColumns: 2,
            desktopColumns: 4,
            children: [
              CompactStatCard(
                title: 'Total Students',
                value: '${stats.totalStudents}',
                icon: AppIcons.people,
                color: AppColors.studentColor,
              ),
              CompactStatCard(
                title: 'Total Teachers',
                value: '${stats.totalTeachers}',
                icon: AppIcons.school,
                color: AppColors.teacherColor,
              ),
              CompactStatCard(
                title: 'Active Classes',
                value: '${stats.totalActiveClasses}',
                icon: AppIcons.playCircle,
                color: AppColors.success,
              ),
              CompactStatCard(
                title: 'Attendance Today',
                value: '${stats.studentsPresent}',
                subtitle: '${stats.studentsAbsent} absent',
                icon: AppIcons.checkCircle,
                color: AppColors.accent,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveCampusSection extends StatelessWidget {
  final model_user.User? profile;
  final AsyncValue<List<ClassroomStatus>> classroomStatusAsync;
  const _LiveCampusSection({required this.profile, required this.classroomStatusAsync});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(title: 'Live Campus', icon: AppIcons.sensors, color: AppColors.success),
        const SizedBox(height: AppSpacing.md),
        classroomStatusAsync.when(
          loading: () => const LoadingIndicator(message: 'Loading live classes...'),
          error: (_, __) => const _CompactError(),
          data: (classrooms) {
            if (classrooms.isEmpty) {
              return const EmptyState(
                message: 'No active classes right now',
                subtitle: 'Live classroom data will appear here when sessions start',
                icon: AppIcons.school,
              );
            }
            return Column(
              children: [
                ResponsiveGrid(
                  mobileColumns: 2,
                  tabletColumns: 3,
                  desktopColumns: 4,
                  children: [
                    CompactStatCard(title: 'Running Classes', value: '${classrooms.length}', icon: AppIcons.playCircle, color: AppColors.success),
                    CompactStatCard(title: 'Teachers Teaching', value: '${classrooms.where((c) => c.teacherName.isNotEmpty).length}', icon: AppIcons.school, color: AppColors.primary),
                    CompactStatCard(title: 'Students Present', value: '${classrooms.fold<int>(0, (s, c) => s + c.studentsPresent)}', icon: AppIcons.checkCircle, color: AppColors.success),
                    CompactStatCard(title: 'Students Absent', value: '${classrooms.fold<int>(0, (s, c) => s + c.studentsAbsent)}', icon: AppIcons.personOff, color: AppColors.danger),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...classrooms.map((c) => _ClassroomStatusCard(
                  status: c,
                  onTap: () => context.push('/admin/analytics'),
                )),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ClassroomStatusCard extends StatelessWidget {
  final ClassroomStatus status;
  final VoidCallback onTap;

  const _ClassroomStatusCard({required this.status, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final attendanceColor = status.attendancePercentage >= 75
        ? AppColors.success
        : (status.attendancePercentage >= 50 ? AppColors.warning : AppColors.danger);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusXl,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: AppRadius.radiusMd,
              ),
              child: const Icon(AppIcons.school, color: AppColors.success, size: 18),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${status.department} - ${status.year}${status.section}',
                    style: AppTypography.titleSmall,
                  ),
                  Text(
                    '${status.subject} | P${status.currentPeriod}',
                    style: AppTypography.bodySmall,
                  ),
                  Text(
                    'Teacher: ${status.teacherName}',
                    style: AppTypography.mutedSmall,
                  ),
                ],
              ),
            ),
            StatusBadge(
              label: '${status.attendancePercentage.round()}%',
              color: attendanceColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagementSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(title: 'Management', icon: AppIcons.settings, color: AppColors.primary),
        const SizedBox(height: AppSpacing.md),
        ResponsiveGrid(
          mobileColumns: 2,
          tabletColumns: 3,
          desktopColumns: 4,
          children: [
            QuickAction(icon: AppIcons.people, label: 'Students', color: AppColors.studentColor, onTap: () => context.push('/admin/users')),
            QuickAction(icon: AppIcons.school, label: 'Teachers', color: AppColors.teacherColor, onTap: () => context.push('/admin/users')),
            QuickAction(icon: AppIcons.business, label: 'Departments', color: AppColors.accent, onTap: () => context.push('/admin/departments')),
            QuickAction(icon: AppIcons.peopleAlt, label: 'Sections', color: AppColors.warning, onTap: () => context.push('/admin/academic-structure')),
            QuickAction(icon: AppIcons.book, label: 'Subjects', color: AppColors.success, onTap: () => context.push('/admin/subjects')),
            QuickAction(icon: AppIcons.calendar, label: 'Timetable', color: AppColors.primary, onTap: () => context.push('/admin/timetable')),
            QuickAction(icon: AppIcons.location, label: 'Zones', color: AppColors.accent, onTap: () => context.push('/zones')),
            QuickAction(icon: AppIcons.analytics, label: 'Analytics', color: AppColors.danger, onTap: () => context.push('/admin/analytics')),
          ],
        ),
      ],
    );
  }
}

class _ReportsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel(title: 'Reports', icon: AppIcons.assessment, color: AppColors.accent),
        const SizedBox(height: AppSpacing.md),
        ResponsiveGrid(
          mobileColumns: 2,
          tabletColumns: 2,
          desktopColumns: 4,
          children: [
            QuickAction(icon: AppIcons.assessment, label: 'Attendance Reports', color: AppColors.success, onTap: () => context.push('/admin/reports')),
            QuickAction(icon: AppIcons.person, label: 'Student Reports', color: AppColors.primary, onTap: () => context.push('/admin/reports')),
            QuickAction(icon: AppIcons.school, label: 'Teacher Reports', color: AppColors.teacherColor, onTap: () => context.push('/admin/reports')),
            QuickAction(icon: AppIcons.business, label: 'Department Reports', color: AppColors.accent, onTap: () => context.push('/admin/reports')),
          ],
        ),
      ],
    );
  }
}

class _CompactStatsShimmer extends StatelessWidget {
  const _CompactStatsShimmer();

  @override
  Widget build(BuildContext context) {
    return ResponsiveGrid(
      mobileColumns: 2,
      tabletColumns: 2,
      desktopColumns: 4,
      children: List.generate(4, (_) => const LoadingSkeleton(height: 96)),
    );
  }
}

class _CompactError extends StatelessWidget {
  final VoidCallback? onRetry;
  const _CompactError({this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ErrorState(message: 'Something went wrong.', onRetry: onRetry);
  }
}