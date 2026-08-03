import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../auth/auth_notifier.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/models/od_request.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ble_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final teacherProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final teacherZonesProvider = StreamProvider<List<Zone>>((ref) {
  final profileAsync = ref.watch(teacherProfileProvider);
  return profileAsync.when(
    data: (user) {
      if (user == null || user.teacherId == null) {
        return Stream.value(<Zone>[]);
      }
      return FirebaseService().getZones().map((zones) {
        return zones.where((zone) =>
          zone.assignedTeacherId == user.teacherId
        ).toList();
      });
    },
    loading: () => Stream.value(<Zone>[]),
    error: (_, __) => Stream.value(<Zone>[]),
  );
});

class TeacherDashboard extends ConsumerStatefulWidget {
  const TeacherDashboard({super.key});

  @override
  ConsumerState<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends ConsumerState<TeacherDashboard> {
  final BLEService _bleService = BLEService();
  Session? _activeSession;
  Zone? _activeZone;
  bool _isAdvertising = false;
  int _presentCount = 0;
  int _absentCount = 0;
  int _totalStudents = 0;
  List<ODRequest> _pendingODRequests = [];

  @override
  void initState() {
    super.initState();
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
    FirebaseService().getODRequestsByTeacher('current_teacher_id').listen((requests) {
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
        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        status: 'active',
        startedAt: DateTime.now(),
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
          SnackBar(
            content: const Row(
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.notifications),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notifications coming soon')),
              );
            },
          ),
          IconButton(
            icon: const Icon(AppIcons.settings),
            onPressed: () => context.push('/teacher/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Error: $err'),
        data: (profile) {
          return RefreshIndicator(
            onRefresh: () async {
              await _checkActiveSession();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Header
                  _TeacherProfileHeader(profile: profile),
                  const SizedBox(height: 16),

                  // Active Session Card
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
                  const SizedBox(height: 16),

                  // Quick Actions
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _TeacherQuickActions(
                    pendingODCount: _pendingODRequests.length,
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

// ─── Teacher Profile Header ───────────────────────────────────────────────

class _TeacherProfileHeader extends StatelessWidget {
  final model_user.User? profile;

  const _TeacherProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                (profile?.name ?? '?').isNotEmpty ? (profile!.name[0].toUpperCase()) : '?',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.name ?? 'Teacher',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile?.department ?? 'N/A',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                Text(
                  'ID: ${profile?.teacherId ?? "N/A"}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.person, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text(
                  'Teacher',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Active Session Card ──────────────────────────────────────────────────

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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.successGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(AppIcons.sensors, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Live Session Active',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(AppIcons.schedule, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                'Section ${zone.section} - Period ${zone.periodNo}',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(AppIcons.location, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                '${zone.startTime} - ${zone.endTime}',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _LiveStatChip(
                icon: AppIcons.people,
                label: 'Present',
                count: presentCount,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              _LiveStatChip(
                icon: AppIcons.personOff,
                label: 'Absent',
                count: absentCount,
                color: Colors.white70,
              ),
              const SizedBox(width: 12),
              _LiveStatChip(
                icon: AppIcons.peopleAlt,
                label: 'Total',
                count: totalStudents,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onEndSession,
              icon: const Icon(AppIcons.stop, size: 18),
              label: const Text('End Session'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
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

  const _LiveStatChip({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── No Active Session Card ───────────────────────────────────────────────

class _NoActiveSessionCard extends StatelessWidget {
  final List<Zone> zones;
  final Function(Zone) onStartSession;

  const _NoActiveSessionCard({
    required this.zones,
    required this.onStartSession,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(AppIcons.playCircleOutline, size: 20, color: AppColors.mutedText),
              SizedBox(width: 8),
              Text(
                'No Active Session',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (zones.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'No assigned zones found. Contact administrator.',
                style: TextStyle(color: AppColors.mutedText),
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(AppIcons.school, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Section ${zone.section} - Period ${zone.periodNo}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                ),
                Text(
                  '${zone.dayOfWeek} | ${zone.startTime} - ${zone.endTime}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onStart,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Start', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ─── Teacher Quick Actions ────────────────────────────────────────────────

class _TeacherQuickActions extends StatelessWidget {
  final int pendingODCount;

  const _TeacherQuickActions({required this.pendingODCount});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickActionCard(
        icon: AppIcons.approval,
        label: 'OD Requests',
        count: pendingODCount,
        color: AppColors.warning,
        onTap: () => context.push('/teacher/od-approvals'),
      ),
      _QuickActionCard(
        icon: AppIcons.people,
        label: 'Student Roster',
        color: AppColors.primary,
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Roster feature coming soon')),
          );
        },
      ),
      _QuickActionCard(
        icon: AppIcons.assessment,
        label: 'Reports',
        color: AppColors.accent,
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reports coming soon')),
          );
        },
      ),
      _QuickActionCard(
        icon: AppIcons.barChart,
        label: 'Analytics',
        color: const Color(0xFF7C3AED),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Analytics coming soon')),
          );
        },
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) => actions[index],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkText,
                    ),
                  ),
                ],
              ),
              if (count != null && count! > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}