import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_notifier.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/models/od_request.dart';
import '../../core/models/timetable_entry.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ble_service.dart';
import '../../core/services/teacher_workload_service.dart';
import '../../core/services/timezone_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_compact.dart';

final teacherProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final teacherZonesProvider = StreamProvider<List<Zone>>((ref) {
  final profileAsync = ref.watch(teacherProfileProvider);
  return profileAsync.when(
    data: (user) {
      if (user == null) {
        return Stream.value(<Zone>[]);
      }
      return FirebaseService().getZones().map((zones) {
        // Match zones by:
        //  1. teacherId (if the teacher registered one)
        //  2. uid (always matches the authenticated user)
        //  3. teacherName (admin may have typed the teacher's name)
        //  4. teacher ID lowercased/uppercased variants for resilience
        final ids = <String>{
          if (user.teacherId != null && user.teacherId!.trim().isNotEmpty) user.teacherId!.trim(),
          if (user.employeeId != null && user.employeeId!.trim().isNotEmpty) user.employeeId!.trim(),
          user.uid,
        };
        final names = <String>{
          if (user.name.trim().isNotEmpty) user.name.trim().toLowerCase(),
        };
        return zones.where((zone) {
          if (zone.assignedTeacherId.trim().isEmpty) return false;
          final zoneId = zone.assignedTeacherId.trim();
          final zoneIdLower = zoneId.toLowerCase();
          return ids.contains(zoneId) ||
                 ids.any((id) => id.toLowerCase() == zoneIdLower) ||
                 (zone.teacherName?.trim().isNotEmpty == true &&
                     names.contains(zone.teacherName!.trim().toLowerCase()));
        }).toList();
      });
    },
    loading: () => Stream.value(<Zone>[]),
    error: (_, __) => Stream.value(<Zone>[]),
  );
});

final teacherWorkloadProvider = FutureProvider<TeacherWorkload>((ref) async {
  final profileAsync = ref.watch(teacherProfileProvider);
  final user = profileAsync.value;
  if (user == null) return TeacherWorkload.empty();
  return TeacherWorkloadService().getTeacherWorkload(user.uid);
});

class TeacherDashboard extends ConsumerStatefulWidget {
  const TeacherDashboard({super.key});

  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  final BLEService _bleService = BLEService();
  final TimezoneService _timezone = TimezoneService();
  Session? _activeSession;
  Zone? _activeZone;
  bool _isAdvertising = false;
  int _presentCount = 0;
  int _absentCount = 0;
  int _totalStudents = 0;
  List<ODRequest> _pendingODRequests = [];
  DateTime? _appStartedAt;

  @override
  void initState() {
    super.initState();
    _appStartedAt = DateTime.now();
    _checkActiveSession();
    _loadPendingODRequests();
  }

  @override
  void dispose() {
    _bleService.dispose();
    super.dispose();
  }

  Future<void> _checkActiveSession() async {
    final zonesAsync = ref.read(teacherZonesProvider);
    final zones = zonesAsync.value ?? [];
    if (zones.isEmpty) return;

    for (final zone in zones) {
      try {
        final sessions = await FirebaseService().getSessionsByZone(zone.zoneId).first;
        final activeSession = sessions.where((s) => s.status == 'active').firstOrNull;
        if (activeSession != null) {
          setState(() {
            _activeSession = activeSession;
            _activeZone = zone;
            _isAdvertising = true;
          });
          _listenToAttendance(activeSession.sessionId);
          break;
        }
      } catch (_) {}
    }
  }

  void _listenToAttendance(String sessionId) {
    FirebaseService().getAttendanceLogsBySession(sessionId).listen((logs) {
      if (mounted) {
        setState(() {
          _presentCount = logs.where((l) => l.status == 'present').length;
          _absentCount = logs.where((l) => l.status == 'absent').length;
          _totalStudents = _presentCount + _absentCount;
        });
      }
    });
  }

  Future<void> _loadPendingODRequests() async {
    final authState = ref.read(authProvider);
    final uid = authState.uid;
    if (uid == null) return;
    FirebaseService().getODRequestsByTeacher(uid).listen((requests) {
      if (mounted) {
        setState(() => _pendingODRequests = requests.where((r) => r.status == 'pending').toList());
      }
    });
  }

  Future<void> _startSession(Zone zone) async {
    final teacherId = ref.read(authProvider).uid;
    if (teacherId == null) return;

    try {
      final session = Session(
        sessionId: DateTime.now().millisecondsSinceEpoch.toString(),
        zoneId: zone.zoneId,
        date: _timezone.todayDateString(),
        status: 'active',
        startedAt: DateTime.now(),
        teacherId: teacherId,
        subject: zone.subject,
        section: zone.section,
        department: zone.department,
      );

      await FirebaseService().createSession(session);
      await _bleService.startAdvertising(zone: zone, teacherId: teacherId);

      setState(() {
        _activeSession = session;
        _activeZone = zone;
        _isAdvertising = true;
      });

      _listenToAttendance(session.sessionId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(AppIcons.checkCircle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Text('Session started successfully!'),
              ],
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting session: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_activeSession == null) return;

    try {
      await _bleService.stopAdvertising();

      final endedSession = _activeSession!.copyWith(
        status: 'completed',
        endedAt: DateTime.now(),
      );
      await FirebaseService().updateSession(endedSession);

      setState(() {
        _isAdvertising = false;
        _activeSession = null;
        _activeZone = null;
        _presentCount = 0;
        _absentCount = 0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(AppIcons.checkCircle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Expanded(child: Text('Session ended — finalizing attendance...')),
              ],
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error ending session: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(teacherProfileProvider);
    final zonesAsync = ref.watch(teacherZonesProvider);
    final workloadAsync = ref.watch(teacherWorkloadProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.notifications),
            tooltip: 'Notifications',
            onPressed: () => context.push('/teacher/notifications'),
          ),
          IconButton(
            icon: const Icon(AppIcons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/teacher/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Something went wrong loading your profile.', onRetry: () => ref.invalidate(teacherProfileProvider)),
        data: (profile) {
          return RefreshIndicator(
            onRefresh: () async {
              await _checkActiveSession();
              ref.invalidate(teacherWorkloadProvider);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TeacherProfileHeader(profile: profile),
                  const SizedBox(height: AppSpacing.lg),

                  workloadAsync.when(
                    loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator())),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (workload) => _WorkloadSummaryCard(workload: workload),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  if (_activeSession != null && _activeZone != null)
                    _ActiveSessionCard(
                      zone: _activeZone!,
                      session: _activeSession!,
                      presentCount: _presentCount,
                      absentCount: _absentCount,
                      totalStudents: _totalStudents,
                      isAdvertising: _isAdvertising,
                      onEndSession: _endSession,
                    )
                  else
                    _NoActiveSessionCard(
                      zones: zonesAsync.value ?? [],
                      onStartSession: _startSession,
                    ),
                  const SizedBox(height: AppSpacing.lg),

                  workloadAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (workload) => _TodayScheduleCard(
                      workload: workload,
                      zones: zonesAsync.value ?? [],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _AppUsageCard(startedAt: _appStartedAt),
                  const SizedBox(height: AppSpacing.lg),

                  const Text('Quick Actions', style: AppTypography.headlineSmall),
                  const SizedBox(height: AppSpacing.md),
                  _TeacherQuickActions(
                    pendingODCount: _pendingODRequests.length,
                    zones: zonesAsync.value ?? [],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── App Usage Card ───────────────────────────────────────────────────

class _AppUsageCard extends StatelessWidget {
  final DateTime? startedAt;
  final TimezoneService _timezone = TimezoneService();

  _AppUsageCard({this.startedAt});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sessionDuration = startedAt != null ? now.difference(startedAt!) : Duration.zero;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('App Usage', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'App usage is based on your login/activity, not teaching hours.',
            style: TextStyle(fontSize: 11, color: AppColors.mutedText),
          ),
          const SizedBox(height: AppSpacing.md),
          ResponsiveGrid(
            mobileColumns: 3,
            tabletColumns: 3,
            desktopColumns: 3,
            children: [
              _UsageStat(
                label: 'Today',
                value: _timezone.formatDuration(sessionDuration),
                icon: AppIcons.timer,
                color: AppColors.primary,
              ),
              _UsageStat(
                label: 'Last Active',
                value: 'Now',
                icon: AppIcons.schedule,
                color: AppColors.success,
              ),
              _UsageStat(
                label: 'Session',
                value: 'Active',
                icon: AppIcons.playCircle,
                color: AppColors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UsageStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _UsageStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.radiusMd,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTypography.titleSmall.copyWith(color: color)),
          Text(label, style: AppTypography.mutedSmall),
        ],
      ),
    );
  }
}

// ─── Workload Summary Card (compact) ───────────────────────────────────

class _WorkloadSummaryCard extends StatelessWidget {
  final TeacherWorkload workload;

  const _WorkloadSummaryCard({required this.workload});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's Schedule", style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          ResponsiveGrid(
            mobileColumns: 3,
            tabletColumns: 3,
            desktopColumns: 3,
            children: [
              _WorkloadStat(label: 'Classes', value: '${workload.todayTimetable.length}', icon: AppIcons.schedule, color: AppColors.primary),
              _WorkloadStat(label: 'Hours/Week', value: workload.totalWorkingHours.toStringAsFixed(1), icon: AppIcons.timer, color: AppColors.accent),
              _WorkloadStat(label: 'Subjects', value: '${workload.subjects.length}', icon: AppIcons.book, color: AppColors.teacherColor),
            ],
          ),
          if (workload.currentPeriod != null) ...[
            const SizedBox(height: AppSpacing.md),
            _PeriodInfo(
              icon: AppIcons.playCircle,
              color: AppColors.success,
              title: 'Current: ${workload.currentPeriod!.subject}',
              subtitle: '${workload.currentPeriod!.section} | P${workload.currentPeriod!.periodNo} | ${workload.currentPeriod!.startTime} - ${workload.currentPeriod!.endTime}',
            ),
          ],
          if (workload.nextPeriod != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _PeriodInfo(
              icon: AppIcons.schedule,
              color: AppColors.primary,
              title: 'Next: ${workload.nextPeriod!.subject}',
              subtitle: '${workload.nextPeriod!.section} | P${workload.nextPeriod!.periodNo} | ${workload.nextPeriod!.startTime} - ${workload.nextPeriod!.endTime}',
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodInfo extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _PeriodInfo({required this.icon, required this.color, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.radiusMd,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.titleSmall),
                Text(subtitle, style: AppTypography.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkloadStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _WorkloadStat({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.radiusMd,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTypography.titleMedium.copyWith(color: color)),
          Text(label, style: AppTypography.mutedSmall),
        ],
      ),
    );
  }
}

// ─── Today's Schedule Card (compact) ───────────────────────────────────

class _TodayScheduleCard extends StatelessWidget {
  final TeacherWorkload workload;
  final List<Zone> zones;

  const _TodayScheduleCard({required this.workload, required this.zones});

  @override
  Widget build(BuildContext context) {
    if (workload.todayTimetable.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's Classes", style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          ...workload.todayTimetable.map((entry) => _ScheduleItem(
            entry: entry,
            zones: zones,
          )),
        ],
      ),
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  final TimetableEntry entry;
  final List<Zone> zones;

  const _ScheduleItem({required this.entry, required this.zones});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = _parseMinutes(entry.startTime);
    final endMinutes = _parseMinutes(entry.endTime);
    final isActive = currentMinutes >= startMinutes && currentMinutes <= endMinutes;

    // Find matching zone for this timetable entry
    final matchingZone = zones.firstWhere(
      (z) =>
          z.department == entry.department &&
          z.section == entry.section &&
          z.periodNo == entry.periodNo &&
          z.dayOfWeek.toLowerCase() == entry.dayOfWeek.toLowerCase(),
      orElse: () => Zone(
        zoneId: entry.id,
        section: entry.section,
        assignedTeacherId: entry.teacherId,
        periodNo: entry.periodNo,
        dayOfWeek: entry.dayOfWeek,
        startTime: entry.startTime,
        endTime: entry.endTime,
        studentWhitelist: const [],
        backupTeacherOrder: const [],
        department: entry.department,
        year: entry.year,
        subject: entry.subject,
        teacherName: entry.teacherName,
      ),
    );

    return InkWell(
      onTap: () => context.push('/teacher/session/${matchingZone.zoneId}'),
      borderRadius: AppRadius.radiusMd,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withValues(alpha: 0.05) : AppColors.background,
          borderRadius: AppRadius.radiusMd,
          border: isActive ? Border.all(color: AppColors.primary.withValues(alpha: 0.3)) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.mutedText.withValues(alpha: 0.1),
                borderRadius: AppRadius.radiusMd,
              ),
              child: Center(
                child: Text(
                  'P${entry.periodNo}',
                  style: AppTypography.titleSmall.copyWith(
                    color: isActive ? Colors.white : AppColors.mutedText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.subject, style: AppTypography.titleSmall),
                  Text('${entry.section} | ${entry.startTime} - ${entry.endTime}', style: AppTypography.bodySmall),
                ],
              ),
            ),
            if (isActive)
              StatusBadge(label: 'Now', color: AppColors.success),
            const Icon(AppIcons.chevronRight, size: 16, color: AppColors.mutedText),
          ],
        ),
      ),
    );
  }

  int _parseMinutes(String time) {
    try {
      final parts = time.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    } catch (_) {
      return 0;
    }
  }
}

// ─── Teacher Profile Header (compact) ───────────────────────────────────

class _TeacherProfileHeader extends StatelessWidget {
  final model_user.User? profile;

  const _TeacherProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    return ProfileHeader(
      name: profile?.name ?? 'Teacher',
      subtitle: '${profile?.department ?? 'N/A'} • ID: ${profile?.teacherId ?? profile?.uid ?? 'N/A'}',
      roleLabel: 'Teacher',
      roleIcon: AppIcons.teacher,
      color: AppColors.teacherColor,
      avatarText: (profile?.name ?? 'T').isNotEmpty ? (profile!.name[0].toUpperCase()) : 'T',
      onTap: () => context.push('/teacher/profile'),
    );
  }
}

// ─── Active Session Card (compact) ──────────────────────────────────────

class _ActiveSessionCard extends StatelessWidget {
  final Zone zone;
  final Session session;
  final int presentCount;
  final int absentCount;
  final int totalStudents;
  final bool isAdvertising;
  final VoidCallback onEndSession;

  const _ActiveSessionCard({
    required this.zone,
    required this.session,
    required this.presentCount,
    required this.absentCount,
    required this.totalStudents,
    required this.isAdvertising,
    required this.onEndSession,
  });

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(session.startedAt);
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(AppIcons.sensors, color: AppColors.success, size: 20),
                  SizedBox(width: AppSpacing.sm),
                  Text('Live Session Active', style: AppTypography.headlineSmall),
                ],
              ),
              StatusBadge(
                label: '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                color: AppColors.success,
                icon: AppIcons.timer,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(AppIcons.schedule, size: 16, color: AppColors.mutedText),
              const SizedBox(width: AppSpacing.xs),
              Text('Section ${zone.section} - Period ${zone.periodNo}', style: AppTypography.bodyMedium),
            ],
          ),
          Row(
            children: [
              const Icon(AppIcons.location, size: 16, color: AppColors.mutedText),
              const SizedBox(width: AppSpacing.xs),
              Text('${zone.startTime} - ${zone.endTime}', style: AppTypography.bodyMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ResponsiveGrid(
            mobileColumns: 3,
            tabletColumns: 3,
            desktopColumns: 3,
            children: [
              _LiveStatChip(icon: AppIcons.people, label: 'Present', count: presentCount, color: AppColors.success),
              _LiveStatChip(icon: AppIcons.personOff, label: 'Absent', count: absentCount, color: AppColors.danger),
              _LiveStatChip(icon: AppIcons.peopleAlt, label: 'Total', count: totalStudents, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/teacher/session/${zone.zoneId}'),
                  icon: const Icon(AppIcons.people, size: 18),
                  label: const Text('View Roster'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onEndSession,
                  icon: const Icon(AppIcons.stop, size: 18),
                  label: const Text('End Session'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiveStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _LiveStatChip({required this.icon, required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.radiusMd,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: AppSpacing.xs),
          Text('$count', style: AppTypography.titleMedium.copyWith(color: color)),
          Text(label, style: AppTypography.mutedSmall),
        ],
      ),
    );
  }
}

// ─── No Active Session Card (compact) ───────────────────────────────────

class _NoActiveSessionCard extends StatelessWidget {
  final List<Zone> zones;
  final Function(Zone) onStartSession;

  const _NoActiveSessionCard({required this.zones, required this.onStartSession});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(AppIcons.playCircleOutline, size: 20, color: AppColors.mutedText),
              SizedBox(width: AppSpacing.sm),
              Text('No Active Session', style: AppTypography.headlineSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (zones.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.radiusMd,
              ),
              child: Text(
                'No assigned zones found. Contact administrator.',
                style: AppTypography.bodySmall,
              ),
            )
          else
            ...zones.map((zone) => _ZoneSessionCard(
              zone: zone,
              onStart: () => onStartSession(zone),
            )),
        ],
      ),
    );
  }
}

class _ZoneSessionCard extends StatelessWidget {
  final Zone zone;
  final VoidCallback onStart;

  const _ZoneSessionCard({required this.zone, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.radiusMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: AppRadius.radiusMd,
            ),
            child: Icon(AppIcons.school, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Section ${zone.section} - Period ${zone.periodNo}', style: AppTypography.titleSmall),
                Text('${zone.dayOfWeek} | ${zone.startTime} - ${zone.endTime}', style: AppTypography.bodySmall),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onStart,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            child: const Text('Start', style: AppTypography.buttonSmall),
          ),
        ],
      ),
    );
  }
}

// ─── Teacher Quick Actions (compact) ────────────────────────────────────

class _TeacherQuickActions extends StatelessWidget {
  final int pendingODCount;
  final List<Zone> zones;

  const _TeacherQuickActions({required this.pendingODCount, required this.zones});

  @override
  Widget build(BuildContext context) {
    final actions = [
      QuickAction(
        icon: AppIcons.approval,
        label: 'OD Requests',
        badgeCount: pendingODCount,
        color: AppColors.warning,
        onTap: () => context.push('/teacher/od-approvals'),
      ),
      QuickAction(
        icon: AppIcons.people,
        label: 'Student Roster',
        color: AppColors.primary,
        onTap: () => context.push('/teacher/rosters'),
      ),
      QuickAction(
        icon: AppIcons.assessment,
        label: 'Reports',
        color: AppColors.accent,
        onTap: () => context.push('/teacher/reports'),
      ),
      QuickAction(
        icon: AppIcons.playCircle,
        label: 'Start Session',
        color: AppColors.success,
        onTap: () {
          if (zones.isNotEmpty) {
            context.push('/teacher/session/${zones.first.zoneId}');
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No assigned zones. Contact administrator.')),
            );
          }
        },
      ),
    ];

    return ResponsiveGrid(
      mobileColumns: 2,
      tabletColumns: 4,
      desktopColumns: 4,
      children: actions,
    );
  }
}