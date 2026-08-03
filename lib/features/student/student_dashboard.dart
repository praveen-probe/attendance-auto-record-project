import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ble_service.dart';
import '../../core/services/presence_tracker_service.dart';
import '../../core/services/attendance_computation_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final studentProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final studentZonesProvider = StreamProvider<List<Zone>>((ref) {
  final profileAsync = ref.watch(studentProfileProvider);
  return profileAsync.when(
    data: (user) {
      if (user == null || user.section == null) {
        return Stream.value(<Zone>[]);
      }
      return FirebaseService().getZones().map((zones) {
        return zones.where((zone) {
          // Check section match
          if (zone.section != user.section) return false;
          // Check student whitelist if not empty
          if (zone.studentWhitelist.isNotEmpty &&
              !zone.studentWhitelist.contains(user.uid)) {
            return false;
          }
          return true;
        }).toList();
      });
    },
    loading: () => Stream.value(<Zone>[]),
    error: (_, __) => Stream.value(<Zone>[]),
  );
});

class StudentDashboard extends ConsumerStatefulWidget {
  const StudentDashboard({super.key});

  @override
  ConsumerState<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends ConsumerState<StudentDashboard> {
  final BLEService _bleService = BLEService();
  final PresenceTrackerService _presenceTrackerService = PresenceTrackerService();
  final AttendanceComputationService _computationService = AttendanceComputationService();

  bool _isScanning = false;
  bool _isConnected = false;
  String _statusMessage = 'Initializing...';
  bool _simulateOnWeb = false;
  Timer? _simulationTimer;
  Timer? _timetableTimer;

  Zone? _currentZone;
  Session? _activeSession;
  String _todayPresentRate = '0%';
  String _todayAbsentRate = '0%';
  double _overallAttendancePercentage = 0.0;

  @override
  void initState() {
    super.initState();
    _startTimetableCheck();
    _loadTodayStats();
    _loadOverallAttendance();
  }

  @override
  void dispose() {
    _timetableTimer?.cancel();
    _simulationTimer?.cancel();
    _presenceTrackerService.reset();
    _bleService.dispose();
    super.dispose();
  }

  void _startTimetableCheck() {
    _checkTimetable();
    _timetableTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkTimetable();
    });
  }

  Future<void> _loadTodayStats() async {
    final authState = ref.read(authProvider);
    if (authState.uid == null) return;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final stats = await _computationService.computeHalfDayAttendance(
        studentId: authState.uid!,
        date: todayStr,
      );

      if (mounted) {
        setState(() {
          int presentCount = 0;
          int totalCount = 0;
          if (stats['morning'] != 'no_classes' && stats['morning'] != 'error') {
            totalCount++;
            if (stats['morning'] == 'present') presentCount++;
          }
          if (stats['afternoon'] != 'no_classes' && stats['afternoon'] != 'error') {
            totalCount++;
            if (stats['afternoon'] == 'present') presentCount++;
          }

          if (totalCount > 0) {
            final presentPct = (presentCount / totalCount * 100).round();
            _todayPresentRate = '$presentPct%';
            _todayAbsentRate = '${100 - presentPct}%';
          } else {
            _todayPresentRate = '0%';
            _todayAbsentRate = '0%';
          }
        });
      }
    } catch (_) {
      // Silently handle - stats will show as 0%
    }
  }

  Future<void> _loadOverallAttendance() async {
    final authState = ref.read(authProvider);
    if (authState.uid == null) return;

    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, 1);
      final pct = await _computationService.getOverallAttendancePercentage(
        studentId: authState.uid!,
        startDate: startDate,
        endDate: now,
      );
      if (mounted) {
        setState(() => _overallAttendancePercentage = pct);
      }
    } catch (_) {
      // Silently handle
    }
  }

  String _getDayOfWeek(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  int _parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      return hours * 60 + minutes;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _checkTimetable() async {
    final zonesAsync = ref.read(studentZonesProvider);
    final zones = zonesAsync.value ?? [];
    if (zones.isEmpty) {
      if (mounted) {
        setState(() {
          _currentZone = null;
          _activeSession = null;
          _statusMessage = 'No registered classes found for your section.';
        });
      }
      return;
    }

    final now = DateTime.now();
    final currentDay = _getDayOfWeek(now);
    final currentTime = now.hour * 60 + now.minute;

    Zone? matchedZone;
    for (final zone in zones) {
      if (zone.dayOfWeek.toLowerCase() == currentDay.toLowerCase()) {
        final start = _parseTimeToMinutes(zone.startTime);
        final end = _parseTimeToMinutes(zone.endTime);
        if (currentTime >= start && currentTime <= end) {
          matchedZone = zone;
          break;
        }
      }
    }

    if (matchedZone == null) {
      if (mounted) {
        setState(() {
          _currentZone = null;
          _activeSession = null;
          _statusMessage = 'No scheduled class at this period.';
        });
      }
      _stopScanning();
      return;
    }

    if (_currentZone?.zoneId != matchedZone.zoneId) {
      setState(() {
        _currentZone = matchedZone;
        _activeSession = null;
        _statusMessage = 'Upcoming period: ${matchedZone!.section} - Period ${matchedZone.periodNo}. Waiting for class session...';
      });
    }

    // Check if an active session exists for this zone
    try {
      final sessions = await FirebaseService().getSessionsByZone(matchedZone.zoneId).first;
      final activeSession = sessions.where((s) => s.status == 'active').firstOrNull;

      if (activeSession != null) {
        if (_activeSession?.sessionId != activeSession.sessionId) {
          setState(() {
            _activeSession = activeSession;
            _statusMessage = 'Session is active! Detecting presence...';
          });
          _startScanning();
        }
      } else {
        if (_activeSession != null) {
          setState(() {
            _activeSession = null;
            _statusMessage = 'Class session has ended.';
          });
          _stopScanning();
        }
      }
    } catch (e) {
      debugPrint('Error getting sessions: $e');
    }
  }

  Future<void> _startScanning() async {
    // Guard: require active session and zone
    final session = _activeSession;
    final zone = _currentZone;
    if (session == null || zone == null) return;

    final studentId = ref.read(authProvider).uid;
    if (studentId == null) return;

    if (kIsWeb || _simulateOnWeb) {
      _startSimulation(studentId: studentId, session: session, zone: zone);
      return;
    }

    try {
      setState(() {
        _isScanning = true;
        _statusMessage = 'Scanning for class signal...';
      });

      final zonesAsync = ref.read(studentZonesProvider);
      final zones = zonesAsync.value ?? [];

      await _bleService.startScanning(
        studentZones: zones,
        studentId: studentId,
        onZoneFound: (zoneId, teacherId, rssi) {
          if (zoneId == zone.zoneId) {
            setState(() {
              _isConnected = true;
              _statusMessage = 'Connected to Class Session';
            });
            _presenceTrackerService.onZoneFound(
              sessionId: session.sessionId,
              studentId: studentId,
            );
          }
        },
        onZoneLost: (zoneId) {
          if (zoneId == zone.zoneId) {
            setState(() {
              _isConnected = false;
              _statusMessage = 'Searching for class signal...';
            });
            _presenceTrackerService.onZoneLost(
              sessionId: session.sessionId,
              studentId: studentId,
            );
          }
        },
      );
    } catch (e) {
      debugPrint('BLE scanning error: $e');
      if (mounted) {
        setState(() {
          _isScanning = false;
          _statusMessage = 'BLE scanning failed. Enabling simulation.';
          _simulateOnWeb = true;
        });
        _startSimulation(studentId: studentId, session: session, zone: zone);
      }
    }
  }

  void _startSimulation({
    required String studentId,
    Session? session,
    Zone? zone,
  }) {
    _simulationTimer?.cancel();

    final safeSession = session ?? _activeSession;

    setState(() {
      _isScanning = true;
      _isConnected = true;
      _statusMessage = 'Connected to Simulated Session';
    });

    if (safeSession != null) {
      _presenceTrackerService.onZoneFound(
        sessionId: safeSession.sessionId,
        studentId: studentId,
      );
    } else {
      setState(() {
        _statusMessage = 'Connected to Simulated BLE. Waiting for active session...';
      });
    }

    // Simulate occasional connection drops or maintain constant connection
    _simulationTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!mounted) {
        _simulationTimer?.cancel();
        return;
      }

      final currentSession = _activeSession;
      if (currentSession == null) {
        _simulationTimer?.cancel();
        return;
      }

      if (_isConnected) {
        setState(() {
          _isConnected = false;
          _statusMessage = 'Simulated Signal Loss...';
        });
        _presenceTrackerService.onZoneLost(
          sessionId: currentSession.sessionId,
          studentId: studentId,
        );

        Future.delayed(const Duration(seconds: 15), () {
          if (mounted && _isScanning) {
            final reconnectSession = _activeSession;
            if (reconnectSession != null) {
              setState(() {
                _isConnected = true;
                _statusMessage = 'Connected to Simulated Session (Reconnected)';
              });
              _presenceTrackerService.onZoneFound(
                sessionId: reconnectSession.sessionId,
                studentId: studentId,
              );
            }
          }
        });
      }
    });
  }

  Future<void> _stopScanning() async {
    _simulationTimer?.cancel();
    _presenceTrackerService.reset();
    await _bleService.stopScanning();
    if (mounted) {
      setState(() {
        _isScanning = false;
        _isConnected = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(studentProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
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
            onPressed: () => context.push('/student/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const _ShimmerLoading(),
        error: (err, _) => ErrorState(
          message: 'Error loading profile: $err',
          onRetry: () => ref.invalidate(studentProfileProvider),
        ),
        data: (profile) {
          if (profile == null) {
            return const ErrorState(
              message: 'Profile details not found.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await _loadTodayStats();
              await _loadOverallAttendance();
              await _checkTimetable();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Card
                  _ProfileCard(profile: profile),
                  const SizedBox(height: 16),

                  // BLE Status Card
                  _BLEStatusCard(
                    statusMessage: _statusMessage,
                    isConnected: _isConnected,
                    isScanning: _isScanning,
                    currentZone: _currentZone,
                    activeSession: _activeSession,
                    simulateOnWeb: _simulateOnWeb,
                    onSimulateToggle: (val) {
                      setState(() => _simulateOnWeb = val ?? false);
                      if (_simulateOnWeb) {
                        _startSimulation(studentId: profile.uid);
                      } else {
                        _stopScanning();
                        _checkTimetable();
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Attendance Overview
                  _AttendanceOverviewCard(
                    overallPercentage: _overallAttendancePercentage,
                    todayPresentRate: _todayPresentRate,
                    todayAbsentRate: _todayAbsentRate,
                  ),
                  const SizedBox(height: 16),

                  // Today's Timetable
                  _TodayTimetableCard(zones: ref.watch(studentZonesProvider).value ?? []),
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
                  _QuickActionsGrid(studentId: profile.uid),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Profile Card ──────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final model_user.User profile;

  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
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
                profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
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
                  profile.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${profile.department ?? "N/A"} - Section ${profile.section ?? "N/A"}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                Text(
                  'Roll No: ${profile.rollNo ?? profile.rollNumber ?? "N/A"}',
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
                Icon(AppIcons.school, color: Colors.white, size: 14),
                SizedBox(width: 4),
                Text(
                  'Student',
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

// ─── BLE Status Card ───────────────────────────────────────────────────────

class _BLEStatusCard extends StatelessWidget {
  final String statusMessage;
  final bool isConnected;
  final bool isScanning;
  final Zone? currentZone;
  final Session? activeSession;
  final bool simulateOnWeb;
  final ValueChanged<bool?> onSimulateToggle;

  const _BLEStatusCard({
    required this.statusMessage,
    required this.isConnected,
    required this.isScanning,
    required this.currentZone,
    required this.activeSession,
    required this.simulateOnWeb,
    required this.onSimulateToggle,
  });

  @override
  Widget build(BuildContext context) {
    final bleStatus = isConnected ? BLEStatus.connected : (isScanning ? BLEStatus.scanning : BLEStatus.disconnected);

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'BLE Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkText,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor(bleStatus).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _statusColor(bleStatus).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _statusColor(bleStatus),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _statusColor(bleStatus).withValues(alpha: 0.5),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _statusLabel(bleStatus),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _statusColor(bleStatus),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _bleIcon(bleStatus),
                size: 20,
                color: _statusColor(bleStatus),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusMessage,
                  style: TextStyle(
                    fontSize: 14,
                    color: isConnected ? AppColors.success : AppColors.mutedText,
                    fontWeight: isConnected ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          if (currentZone != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(AppIcons.schedule, size: 16, color: AppColors.mutedText),
                const SizedBox(width: 6),
                Text(
                  'Period ${currentZone!.periodNo} (${currentZone!.startTime} - ${currentZone!.endTime})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.darkText,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const Icon(AppIcons.location, size: 16, color: AppColors.mutedText),
                const SizedBox(width: 6),
                Text(
                  'Section ${currentZone!.section}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ],
          if (kIsWeb) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  height: 24,
                  child: Checkbox(
                    value: simulateOnWeb,
                    onChanged: onSimulateToggle,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Enable Simulator Mode',
                  style: TextStyle(fontSize: 13, color: AppColors.mutedText),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _statusColor(BLEStatus status) {
    switch (status) {
      case BLEStatus.connected:
        return AppColors.bleConnected;
      case BLEStatus.scanning:
        return AppColors.bleScanning;
      case BLEStatus.disconnected:
        return AppColors.bleDisconnected;
    }
  }

  String _statusLabel(BLEStatus status) {
    switch (status) {
      case BLEStatus.connected:
        return 'Connected';
      case BLEStatus.scanning:
        return 'Scanning';
      case BLEStatus.disconnected:
        return 'Disconnected';
    }
  }

  IconData _bleIcon(BLEStatus status) {
    switch (status) {
      case BLEStatus.connected:
        return AppIcons.bluetoothConnected;
      case BLEStatus.scanning:
        return AppIcons.bluetoothSearching;
      case BLEStatus.disconnected:
        return AppIcons.bluetoothDisabled;
    }
  }
}

enum BLEStatus { connected, scanning, disconnected }

// ─── Attendance Overview Card ──────────────────────────────────────────────

class _AttendanceOverviewCard extends StatelessWidget {
  final double overallPercentage;
  final String todayPresentRate;
  final String todayAbsentRate;

  const _AttendanceOverviewCard({
    required this.overallPercentage,
    required this.todayPresentRate,
    required this.todayAbsentRate,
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
              Icon(AppIcons.trendingUp, size: 20, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Attendance Overview',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // Circular Progress
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: overallPercentage / 100),
                        duration: const Duration(milliseconds: 1500),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return CircularProgressIndicator(
                            value: value,
                            strokeWidth: 6,
                            backgroundColor: AppColors.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.success,
                            ),
                          );
                        },
                      ),
                    ),
                    Text(
                      '${overallPercentage.round()}%',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _StatRow(
                      label: 'Overall',
                      value: '${overallPercentage.round()}%',
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 8),
                    _StatRow(
                      label: 'Today Present',
                      value: todayPresentRate,
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 8),
                    _StatRow(
                      label: 'Today Absent',
                      value: todayAbsentRate,
                      color: AppColors.danger,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ─── Today's Timetable Card ────────────────────────────────────────────────

class _TodayTimetableCard extends StatelessWidget {
  final List<Zone> zones;

  const _TodayTimetableCard({required this.zones});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentDay = _getDayOfWeek(now);

    final todayZones = zones.where((z) =>
      z.dayOfWeek.toLowerCase() == currentDay.toLowerCase()
    ).toList()
      ..sort((a, b) => a.periodNo.compareTo(b.periodNo));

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
              Icon(AppIcons.calendarToday, size: 20, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                "Today's Timetable",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (todayZones.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: Text(
                  'No classes scheduled for today',
                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),
            )
          else
            ...todayZones.map((zone) => _TimetableItem(zone: zone)),
        ],
      ),
    );
  }

  String _getDayOfWeek(DateTime date) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }
}

class _TimetableItem extends StatelessWidget {
  final Zone zone;

  const _TimetableItem({required this.zone});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = _parseMinutes(zone.startTime);
    final endMinutes = _parseMinutes(zone.endTime);
    final isActive = currentMinutes >= startMinutes && currentMinutes <= endMinutes;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primary.withValues(alpha: 0.05) : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: isActive ? Border.all(color: AppColors.primary.withValues(alpha: 0.3)) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : AppColors.mutedText.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'P${zone.periodNo}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.white : AppColors.mutedText,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Section ${zone.section}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                ),
                Text(
                  '${zone.startTime} - ${zone.endTime}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          if (isActive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Active',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ),
        ],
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

// ─── Quick Actions Grid ────────────────────────────────────────────────────

class _QuickActionsGrid extends StatelessWidget {
  final String studentId;

  const _QuickActionsGrid({required this.studentId});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: AppIcons.requestPage,
        label: 'Request OD',
        color: AppColors.primary,
        onTap: () => context.push('/student/od-request'),
      ),
      _QuickAction(
        icon: AppIcons.history,
        label: 'Attendance History',
        color: const Color(0xFF7C3AED),
        onTap: () => context.push('/student/history'),
      ),
      _QuickAction(
        icon: AppIcons.barChart,
        label: 'Reports',
        color: AppColors.accent,
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Reports coming soon')),
          );
        },
      ),
      _QuickAction(
        icon: AppIcons.settings,
        label: 'Settings',
        color: AppColors.mutedText,
        onTap: () => context.push('/student/settings'),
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

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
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
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Shimmer Loading ───────────────────────────────────────────────────────

class _ShimmerLoading extends StatelessWidget {
  const _ShimmerLoading();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _ShimmerBox(height: 100),
          const SizedBox(height: 16),
          _ShimmerBox(height: 140),
          const SizedBox(height: 16),
          _ShimmerBox(height: 160),
          const SizedBox(height: 16),
          _ShimmerBox(height: 200),
        ],
      ),
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  final double height;

  const _ShimmerBox({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

