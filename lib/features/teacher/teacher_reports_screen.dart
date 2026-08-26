import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/attendance_log.dart';
import '../../core/models/session.dart';
import '../../core/services/firebase_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_compact.dart';

final teacherReportsProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final teacherReportsSessionsProvider = StreamProvider<List<Session>>((ref) {
  final profileAsync = ref.watch(teacherReportsProfileProvider);
  return profileAsync.when(
    data: (user) {
      if (user == null) return Stream.value(<Session>[]);
      return FirebaseService().getSessionsByTeacher(user.uid);
    },
    loading: () => Stream.value(<Session>[]),
    error: (_, __) => Stream.value(<Session>[]),
  );
});

class TeacherReportsScreen extends ConsumerStatefulWidget {
  const TeacherReportsScreen({super.key});

  @override
  ConsumerState<TeacherReportsScreen> createState() => _TeacherReportsScreenState();
}

class _TeacherReportsScreenState extends ConsumerState<TeacherReportsScreen> {
  String _selectedSessionId = 'all';
  List<AttendanceLog> _attendanceLogs = [];
  bool _isLoading = false;

  Future<void> _loadAttendance(String sessionId) async {
    setState(() {
      _selectedSessionId = sessionId;
      _isLoading = true;
    });

    try {
      if (sessionId == 'all') {
        final sessions = ref.read(teacherReportsSessionsProvider).value ?? [];
        final allLogs = <AttendanceLog>[];
        for (final session in sessions) {
          final logs = await FirebaseService().getAttendanceLogsBySession(session.sessionId).first;
          allLogs.addAll(logs);
        }
        if (mounted) setState(() => _attendanceLogs = allLogs);
      } else {
        final logs = await FirebaseService().getAttendanceLogsBySession(sessionId).first;
        if (mounted) setState(() => _attendanceLogs = logs);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading attendance: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(teacherReportsSessionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: sessionsAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading sessions...'),
        error: (err, _) => ErrorState(
          message: 'Unable to load sessions. Please try again.',
          onRetry: () => ref.invalidate(teacherReportsSessionsProvider),
        ),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const EmptyState(
              message: 'No sessions found',
              subtitle: 'Sessions will appear here after you start classes',
              icon: AppIcons.assessment,
            );
          }

          // Calculate summary stats
          final presentCount = _attendanceLogs.where((l) => l.status == 'present').length;
          final absentCount = _attendanceLogs.where((l) => l.status == 'absent').length;
          final manualCount = _attendanceLogs.where((l) => l.method == 'MANUAL').length;
          final bleCount = _attendanceLogs.where((l) => l.method == 'BLE').length;

          return Column(
            children: [
              // Session selector
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                color: AppColors.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Session', style: AppTypography.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedSessionId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                      ),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All Sessions')),
                        ...sessions.map((s) => DropdownMenuItem(
                          value: s.sessionId,
                          child: Text('${s.subject ?? 'Class'} - ${s.date}'),
                        )),
                      ],
                      onChanged: (v) => _loadAttendance(v ?? 'all'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Summary stats
              if (_attendanceLogs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: ResponsiveGrid(
                    mobileColumns: 2,
                    tabletColumns: 4,
                    desktopColumns: 4,
                    children: [
                      CompactStatCard(
                        title: 'Present',
                        value: '$presentCount',
                        icon: AppIcons.checkCircle,
                        color: AppColors.success,
                      ),
                      CompactStatCard(
                        title: 'Absent',
                        value: '$absentCount',
                        icon: AppIcons.personOff,
                        color: AppColors.danger,
                      ),
                      CompactStatCard(
                        title: 'BLE',
                        value: '$bleCount',
                        icon: AppIcons.bluetoothConnected,
                        color: AppColors.primary,
                      ),
                      CompactStatCard(
                        title: 'Manual',
                        value: '$manualCount',
                        icon: AppIcons.edit,
                        color: AppColors.warning,
                      ),
                    ],
                  ),
                ),
              // Attendance list
              Expanded(
                child: _isLoading
                    ? const LoadingIndicator(message: 'Loading attendance...')
                    : _attendanceLogs.isEmpty
                        ? const EmptyState(
                            message: 'No attendance records',
                            subtitle: 'Select a session to view attendance',
                            icon: AppIcons.assessment,
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: _attendanceLogs.length,
                            itemBuilder: (context, index) {
                              final log = _attendanceLogs[index];
                              return _AttendanceReportCard(log: log);
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AttendanceReportCard extends StatelessWidget {
  final AttendanceLog log;

  const _AttendanceReportCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final isPresent = log.status == 'present';
    final color = isPresent ? AppColors.success : AppColors.danger;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusLg,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: AppRadius.radiusMd,
            ),
            child: Icon(
              isPresent ? AppIcons.checkCircle : AppIcons.cancel,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Student: ${log.studentId}',
                  style: AppTypography.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Method: ${log.method} • Connected: ${log.totalConnectedMinutes} min',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
                ),
              ],
            ),
          ),
          StatusBadge(
            label: log.status.toUpperCase(),
            color: color,
          ),
        ],
      ),
    );
  }
}