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
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_compact.dart';

final studentProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

/// Student-side presence lifecycle (Sprint 3).
///
/// This is UI state only — it NEVER decides final present/absent. The Cloud
/// Function (`finalizeSessionAttendance`) remains the sole authority; these
/// states only describe what the tracker is currently doing so the dashboard
/// can show one compact, honest status line.
enum _PresenceState {
  idle,
  noActiveClass,
  waitingForSession,
  scanning,
  teacherDetected,
  signalLost,
  bluetoothDisabled,
  permissionRequired,
  unsupported,
  error,
}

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

  /// Fine-grained presence lifecycle for the BLE card UI. Deliberately maps
  /// onto (and is rendered through) the existing [BLEStatus] badge component
  /// rather than introducing a parallel indicator system.
  _PresenceState _presenceState = _PresenceState.idle;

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
          _presenceState = _PresenceState.noActiveClass;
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
          _presenceState = _PresenceState.noActiveClass;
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
        _presenceState = _PresenceState.waitingForSession;
        _statusMessage = 'Upcoming period: ${matchedZone!.section} - Period ${matchedZone.periodNo}. Waiting for class session...';
      });
    }

    // Battery guard: while a scan is running, periodically confirm the
    // adapter is still usable. If Bluetooth is switched off mid-class, stop
    // cleanly and tell the student why — never leave the scanner running.
    if (!kIsWeb && !_simulateOnWeb && _isScanning) {
      final issue = await _bleService.scanReadinessIssue();
      if (issue != null && mounted) {
        await _stopScanning();
        setState(() => _applyBleIssue(issue));
        return;
      }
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
            _presenceState = _PresenceState.waitingForSession;
            _statusMessage = 'Class session has ended.';
          });
          _stopScanning();
        }
      }
    } catch (e) {
      // Firestore/network hiccup: keep any existing scan alive, just surface
      // the state honestly. Do NOT flip into simulation — BLE and network are
      // separate concerns.
      debugPrint('Error getting sessions: $e');
      if (mounted && !_isScanning) {
        setState(() {
          _presenceState = _PresenceState.error;
          _statusMessage = 'Could not reach the server. Retrying...';
        });
      }
    }
  }

  void _applyBleIssue(String issue) {
    switch (issue) {
      case 'bluetooth_disabled':
        _presenceState = _PresenceState.bluetoothDisabled;
        _statusMessage = 'Turn on Bluetooth to record attendance.';
        break;
      case 'permission_required':
        _presenceState = _PresenceState.permissionRequired;
        _statusMessage = 'Bluetooth permission is required for automatic attendance.';
        break;
      case 'unsupported':
        _presenceState = _PresenceState.unsupported;
        _statusMessage = 'Automatic Bluetooth attendance is unavailable on this device.';
        break;
      default:
        _presenceState = _PresenceState.error;
        _statusMessage = 'Bluetooth status could not be determined. Will retry.';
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

    // Pre-flight: classify unsupported / bluetooth-off / permission issues so
    // we never spin the radio (or the permission dialog) pointlessly.
    final issue = await _bleService.scanReadinessIssue();
    if (issue != null) {
      if (mounted) setState(() => _applyBleIssue(issue));
      return;
    }

    try {
      setState(() {
        _isScanning = true;
        _isConnected = false;
        _presenceState = _PresenceState.scanning;
        _statusMessage = 'Searching for classroom…';
      });

      final zonesAsync = ref.read(studentZonesProvider);
      final zones = zonesAsync.value ?? [];

      await _bleService.startScanning(
        studentZones: zones,
        studentId: studentId,
        onZoneFound: (zoneId, teacherId, rssi) {
          if (!mounted || zoneId != zone.zoneId) return;
          setState(() {
            _isConnected = true;
            _presenceState = _PresenceState.teacherDetected;
            _statusMessage = 'Teacher detected — recording presence';
          });
          _presenceTrackerService.onZoneFound(
            sessionId: session.sessionId,
            studentId: studentId,
          );
        },
        onZoneLost: (zoneId) {
          if (!mounted || zoneId != zone.zoneId) return;
          setState(() {
            _isConnected = false;
            _presenceState = _PresenceState.signalLost;
            _statusMessage = 'Signal lost — reconnecting…';
          });
          _presenceTrackerService.onZoneLost(
            sessionId: session.sessionId,
            studentId: studentId,
          );
        },
      );
    } catch (e) {
      debugPrint('BLE scanning error: $e');
      if (mounted) {
        setState(() {
          _isScanning = false;
          _isConnected = false;
          _presenceState = _PresenceState.error;
          _statusMessage = 'Attendance scanning failed. Pull to refresh to retry.';
        });
      }
      // NOTE: intentionally NO automatic simulation fallback on real devices.
      // Fabricating presence after a scan failure would write fake attendance
      // data; the simulator exists only for web/desktop where there is no BLE.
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
            tooltip: 'Notifications',
            onPressed: () => context.push('/student/notifications'),
          ),
          IconButton(
            icon: const Icon(AppIcons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/student/settings'),
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const _ShimmerLoading(),
        error: (err, _) => ErrorState(
          message: 'Something went wrong loading your profile.',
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
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(profile),
                  const SizedBox(height: AppSpacing.lg),

                  _AttendanceOverviewCard(
                    overallPercentage: _overallAttendancePercentage,
                    todayPresentRate: _todayPresentRate,
                    todayAbsentRate: _todayAbsentRate,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  _BLEStatusCard(
                    statusMessage: _statusMessage,
                    isConnected: _isConnected,
                    isScanning: _isScanning,
                    presenceState: _presenceState,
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
                  const SizedBox(height: AppSpacing.lg),

                  _TodayTimetableCard(zones: ref.watch(studentZonesProvider).value ?? []),
                  const SizedBox(height: AppSpacing.lg),

                  const Text('Quick Actions', style: AppTypography.headlineSmall),
                  const SizedBox(height: AppSpacing.md),
                  _QuickActionsGrid(studentId: profile.uid),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(model_user.User profile) {
    return ProfileHeader(
      name: profile.name,
      subtitle: '${profile.department ?? 'N/A'} • Sec ${profile.section ?? 'N/A'} • Roll ${profile.rollNo ?? profile.rollNumber ?? 'N/A'}',
      roleLabel: 'Student',
      roleIcon: AppIcons.student,
      color: AppColors.studentColor,
      avatarText: profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
    );
  }
}

// ─── BLE Status Card (refactored compact) ─────────────────────────────────

class _BLEStatusCard extends StatelessWidget {
  final String statusMessage;
  final bool isConnected;
  final bool isScanning;
  final _PresenceState presenceState;
  final Zone? currentZone;
  final Session? activeSession;
  final bool simulateOnWeb;
  final ValueChanged<bool?> onSimulateToggle;

  const _BLEStatusCard({
    required this.statusMessage,
    required this.isConnected,
    required this.isScanning,
    required this.presenceState,
    required this.currentZone,
    required this.activeSession,
    required this.simulateOnWeb,
    required this.onSimulateToggle,
  });

  @override
  Widget build(BuildContext context) {
    // Map the fine-grained presence lifecycle onto the existing three-way
    // BLEStatus badge so the design system stays unchanged.
    final BLEStatus bleStatus;
    switch (presenceState) {
      case _PresenceState.teacherDetected:
        bleStatus = BLEStatus.connected;
        break;
      case _PresenceState.scanning:
      case _PresenceState.signalLost:
      case _PresenceState.waitingForSession:
        bleStatus = BLEStatus.scanning;
        break;
      default:
        bleStatus = isConnected
            ? BLEStatus.connected
            : (isScanning ? BLEStatus.scanning : BLEStatus.disconnected);
    }
    final statusColor = _statusColor(bleStatus);
    final statusLabel = _statusLabel(bleStatus);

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('BLE Status', style: AppTypography.headlineSmall),
              StatusBadge(label: statusLabel, color: statusColor, icon: _bleIcon(bleStatus)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(_bleIcon(bleStatus), size: 18, color: statusColor),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  statusMessage,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isConnected ? AppColors.success : AppColors.mutedText,
                    fontWeight: isConnected ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          if (currentZone != null) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(AppIcons.schedule, size: 16, color: AppColors.mutedText),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Period ${currentZone!.periodNo} (${currentZone!.startTime} - ${currentZone!.endTime})',
                  style: AppTypography.labelLarge,
                ),
              ],
            ),
            Row(
              children: [
                const Icon(AppIcons.location, size: 16, color: AppColors.mutedText),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Section ${currentZone!.section}',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ],
          if (kIsWeb) ...[
            const SizedBox(height: AppSpacing.md),
            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                value: simulateOnWeb,
                onChanged: onSimulateToggle,
                title: const Text('Enable Simulator Mode', style: AppTypography.bodySmall),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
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

// ─── Attendance Overview Card (compact) ──────────────────────────────────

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
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Attendance Overview', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: overallPercentage / 100),
                        duration: const Duration(milliseconds: 800),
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
                      style: AppTypography.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: Column(
                  children: [
                    _StatRow(label: 'Overall', value: '${overallPercentage.round()}%', color: AppColors.success),
                    const SizedBox(height: AppSpacing.sm),
                    _StatRow(label: 'Today Present', value: todayPresentRate, color: AppColors.success),
                    const SizedBox(height: AppSpacing.sm),
                    _StatRow(label: 'Today Absent', value: todayAbsentRate, color: AppColors.danger),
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

  const _StatRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodySmall),
        Text(
          value,
          style: AppTypography.titleSmall.copyWith(color: color),
        ),
      ],
    );
  }
}

// ─── Today's Timetable Card (compact) ────────────────────────────────────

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
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's Timetable", style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          if (todayZones.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.radiusMd,
              ),
              child: Center(
                child: Text(
                  'No classes scheduled for today',
                  style: AppTypography.bodySmall,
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
                'P${zone.periodNo}',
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
                Text('Section ${zone.section}', style: AppTypography.titleSmall),
                Text('${zone.startTime} - ${zone.endTime}', style: AppTypography.bodySmall),
              ],
            ),
          ),
          if (isActive)
            StatusBadge(label: 'Active', color: AppColors.success),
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

// ─── Quick Actions (compact) ────────────────────────────────────────────

class _QuickActionsGrid extends StatelessWidget {
  final String studentId;

  const _QuickActionsGrid({required this.studentId});

  @override
  Widget build(BuildContext context) {
    final actions = [
      QuickAction(
        icon: AppIcons.requestPage,
        label: 'Request OD',
        color: AppColors.primary,
        onTap: () => context.push('/student/od-request'),
      ),
      QuickAction(
        icon: AppIcons.history,
        label: 'Attendance History',
        color: AppColors.teacherColor,
        onTap: () => context.push('/student/history'),
      ),
      QuickAction(
        icon: AppIcons.calendar,
        label: 'Calendar',
        color: AppColors.accent,
        onTap: () => context.push('/student/history'),
      ),
      QuickAction(
        icon: AppIcons.person,
        label: 'Profile',
        color: AppColors.mutedText,
        onTap: () => context.push('/student/profile'),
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

// ─── Shimmer Loading (compact) ─────────────────────────────────────────

class _ShimmerLoading extends StatelessWidget {
  const _ShimmerLoading();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const LoadingSkeleton(height: 64),
          const SizedBox(height: AppSpacing.lg),
          const LoadingSkeleton(height: 120),
          const SizedBox(height: AppSpacing.lg),
          const LoadingSkeleton(height: 140),
          const SizedBox(height: AppSpacing.lg),
          const LoadingSkeleton(height: 160),
        ],
      ),
    );
  }
}