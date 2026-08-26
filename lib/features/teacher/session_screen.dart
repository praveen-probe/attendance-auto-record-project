import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';

import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/attendance_log.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ble_service.dart';
import '../../core/services/presence_tracker_service.dart';
import '../../shared/widgets/connection_dot.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';

class SessionScreen extends ConsumerStatefulWidget {
  final String zoneId;

  const SessionScreen({super.key, required this.zoneId});

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  final BLEService _bleService = BLEService();
  final PresenceTrackerService _presenceTracker = PresenceTrackerService();
  final Logger _logger = Logger();
  bool _isSessionActive = false;
  Session? _currentSession;
  Zone? _zone;
  String? _teacherId;
  final List<model_user.User> _studentRoster = [];
  final Map<String, bool> _studentPresence = {}; // studentId -> isPresent
  final Map<String, Duration> _studentConnectionTime = {}; // studentId -> connected duration
  final Map<String, DateTime?> _studentLastSeen = {}; // studentId -> last seen
  String? _attendanceMethod; // 'BLE' or 'MANUAL'
  bool _bleUnavailable = false;

  @override
  void initState() {
    super.initState();
    _loadZoneData();
    _loadTeacherId();
    _initializePresenceTracker();
  }

  @override
  void dispose() {
    _bleService.dispose();
    _presenceTracker.reset();
    super.dispose();
  }

  Future<void> _loadTeacherId() async {
    final uid = FirebaseService().getCurrentUid();
    if (uid != null) {
      setState(() => _teacherId = uid);
    }
  }

  Future<void> _loadZoneData() async {
    try {
      final zones = await FirebaseService().getZones().first;
      final zone = zones.firstWhere((z) => z.zoneId == widget.zoneId);
      if (mounted) {
        setState(() => _zone = zone);
        // Load student roster for this zone - get students from department/year/section
        await _loadStudentRoster();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading zone: $e')),
        );
      }
    }
  }

  Future<void> _loadStudentRoster() async {
    if (_zone == null) return;

    try {
      // Load students from the zone's department and year/section
      // This builds the whitelist of students eligible for this zone
      final usersStream = FirebaseService().getUsersStream(
        roleFilter: 'student',
        departmentFilter: _zone?.department,
        limit: 200,
      );

      final users = await usersStream.first;

      setState(() {
        _studentRoster.clear();
        for (final user in users) {
          _studentRoster.add(user);
          // Initialize presence tracking for each student
          _studentPresence[user.uid] = false;
          _studentConnectionTime[user.uid] = Duration.zero;
          _studentLastSeen[user.uid] = null;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading student roster: $e')),
        );
      }
    }
  }

  Future<void> _initializePresenceTracker() async {
    // Listen for zone found/lost from BLE service
    // This connects to the BLEService's onZoneFound/onZoneLost
    // But since BLEService uses callbacks, we'll set up presence tracking differently
    // We'll manually track based on BLE scanning results
    _presenceTracker.reset();
  }

  Future<void> _startSession() async {
    if (_zone == null) return;

    try {
      // Create new session
      final session = Session(
        sessionId: DateTime.now().millisecondsSinceEpoch.toString(),
        zoneId: widget.zoneId,
        date: DateTime.now().toIso8601String().split('T')[0],
        status: 'active',
        startedAt: DateTime.now(),
      );

      await FirebaseService().createSession(session);

      // Start BLE advertising
      await _bleService.startAdvertising(
        zone: _zone!,
        teacherId: _teacherId ?? 'teacher_unknown',
      );

      setState(() {
        _isSessionActive = true;
        _currentSession = session;
        _bleUnavailable = false;
        _attendanceMethod = 'BLE';
      });

      // Reset presence tracker for new session
      _presenceTracker.reset();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session started successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting session: $e')),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_currentSession == null) return;

    try {
      // Stop BLE advertising
      await _bleService.stopAdvertising();

      // Record final presence state before ending
      // The Cloud Function finalizeSessionAttendance will read the real data

      // End the session in Firestore
      final endedSession = _currentSession!.copyWith(
        status: 'completed',
        endedAt: DateTime.now(),
      );
      await FirebaseService().updateSession(endedSession);

      setState(() {
        _isSessionActive = false;
        _currentSession = null;
        _bleUnavailable = false;
        _attendanceMethod = null;
      });

      // Reset presence tracker
      _presenceTracker.reset();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session ended — attendance finalized')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error ending session: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Manual attendance toggle for a student
  Future<void> _toggleStudentPresence(String studentId) async {
    if (!_isSessionActive) return;

    setState(() {
      _studentPresence[studentId] = !_studentPresence[studentId]!;
    });

    // Record the attendance log with method
    final method = _bleUnavailable || _attendanceMethod == 'MANUAL' ? 'MANUAL' : 'BLE';

    final connectionDuration = _studentConnectionTime[studentId] ?? Duration.zero;
    await FirebaseService().createAttendanceLog(AttendanceLog(
      sessionId: _currentSession!.sessionId,
      studentId: studentId,
      status: _studentPresence[studentId]! ? 'present' : 'absent',
      method: method,
      firstConnectedAt: _studentLastSeen[studentId] ?? DateTime.now(),
      lastSeenAt: DateTime.now(),
      totalConnectedMinutes: connectionDuration.inMinutes,
      longestDisconnectMinutes: 0,
    ));

    // Log the action
    if (_studentPresence[studentId]!) {
      _logger.i('Manual: Marked student $studentId as PRESENT');
    } else {
      _logger.i('Manual: Marked student $studentId as ABSENT');
    }
  }

  // Simulated BLE scan result processing
  void _processBleScanResult(String studentId, int rssi) {
    if (!_isSessionActive || _bleUnavailable) return;

    // Update presence tracker
    _presenceTracker.onZoneFound(
      sessionId: _currentSession!.sessionId,
      studentId: studentId,
    );

    // Update local state
    setState(() {
      _studentPresence[studentId] = true;
      _studentLastSeen[studentId] = DateTime.now();

      // Update connection time
      _studentConnectionTime[studentId] = _studentConnectionTime[studentId] ?? Duration.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_zone?.section ?? 'Loading...'),
        actions: [
          IconButton(
            icon: Icon(_bleUnavailable ? AppIcons.warning : AppIcons.bluetoothConnected),
            tooltip: _bleUnavailable ? 'Bluetooth unavailable' : 'BLE status',
            onPressed: _bleUnavailable ? null : () {},
          ),
        ],
      ),
      body: _zone == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _sessionHeader(
                  zone: _zone!,
                  isSessionActive: _isSessionActive,
                  onStartSession: _startSession,
                  onEndSession: _endSession,
                ),
                const Divider(height: 1),
                Expanded(
                  child: _attendanceRoster(),
                ),
              ],
            ),
    );
  }

  Widget _attendanceRoster() {
    if (!_isSessionActive) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              AppIcons.playCircleOutline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Start the class to begin attendance tracking',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    if (_studentRoster.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              AppIcons.peopleAlt,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No students loaded for this zone',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadStudentRoster,
              child: const Text('Reload Students'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: _studentRoster.length,
      itemBuilder: (context, index) {
        final student = _studentRoster[index];
        final isPresent = _studentPresence[student.uid] ?? false;
        final connectionTime = _studentConnectionTime[student.uid] ?? Duration.zero;
        final lastSeen = _studentLastSeen[student.uid];

        return _StudentCard(
          student: student,
          isPresent: isPresent,
          isSessionActive: _isSessionActive,
          connectionTime: connectionTime,
          lastSeen: lastSeen,
          onTogglePresence: _toggleStudentPresence,
          onBleScanUpdate: _processBleScanResult,
        );
      },
    );
  }

  Widget _sessionHeader({
    required Zone zone,
    required bool isSessionActive,
    required VoidCallback onStartSession,
    required VoidCallback onEndSession,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: isSessionActive ? AppColors.success.withValues(alpha: 0.1) : AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${zone.section} - Period ${zone.periodNo}',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              ConnectionDot(isConnected: isSessionActive),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${zone.dayOfWeek} | ${zone.startTime} - ${zone.endTime}',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.mutedText),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'In Session',
                  value: isSessionActive ? 'Yes' : 'No',
                  icon: AppIcons.playCircle,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCard(
                  label: 'Attendance Method',
                  value: _attendanceMethod ?? 'Not started',
                  icon: AppIcons.bluetoothConnected,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isSessionActive ? onEndSession : onStartSession,
              icon: Icon(isSessionActive ? AppIcons.stop : AppIcons.play),
              label: Text(isSessionActive ? 'End Class' : 'Start Class'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSessionActive ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadius.radiusLg,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final model_user.User student;
  final bool isPresent;
  final bool isSessionActive;
  final Duration connectionTime;
  final DateTime? lastSeen;
  final Future<void> Function(String)? onTogglePresence;
  final void Function(String, int)? onBleScanUpdate;

  const _StudentCard({
    required this.student,
    required this.isPresent,
    required this.isSessionActive,
    required this.connectionTime,
    required this.lastSeen,
    required this.onTogglePresence,
    required this.onBleScanUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor = isPresent ? AppColors.success : AppColors.danger;
    final String statusText = isPresent ? 'Present' : 'Absent';
    final String lastSeenText =
        lastSeen != null
            ? 'Last seen: ${DateFormat('HH:mm').format(lastSeen!)}'
            : 'Never connected';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        // Avatar shows connection status
        leading: CircleAvatar(
          backgroundColor: isPresent
              ? AppColors.success.withValues(alpha: 0.2)
              : AppColors.danger.withValues(alpha: 0.2),
          child: Icon(
            isPresent ? AppIcons.check : AppIcons.person,
            color: statusColor,
            size: 20,
          ),
        ),
        title: Text(
          student.name,
          style: AppTypography.bodyMedium,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Roll: ${student.rollNo ?? student.uid.substring(0, 6)}',
              style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
            ),
            if (isSessionActive) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: AppRadius.radiusXs,
                    ),
                    child: Text(
                      statusText,
                      style: AppTypography.bodySmall.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Connection indicator
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isSessionActive && isPresent
                          ? AppColors.success
                          : AppColors.mutedText,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                lastSeenText,
                style: AppTypography.caption.copyWith(color: AppColors.mutedText),
              ),
              Text(
                'Connected: ${connectionTime.inMinutes > 0 ? '${connectionTime.inMinutes} min' : '0 min'}',
                style: AppTypography.caption.copyWith(color: AppColors.mutedText),
              ),
            ] else ...[
              Text(
                'Tap to mark ${isPresent ? 'ABSENT' : 'PRESENT'}',
                style: AppTypography.caption.copyWith(
                  color: isPresent ? AppColors.danger : AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        trailing: isSessionActive
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Manual toggle button
                  Tooltip(
                    message: isPresent ? 'Mark absent' : 'Mark present',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isPresent
                            ? AppColors.danger.withValues(alpha: 0.1)
                            : AppColors.success.withValues(alpha: 0.1),
                        borderRadius: AppRadius.radiusMd,
                      ),
                      child: Icon(
                        isPresent ? AppIcons.close : AppIcons.checkCircle,
                        color: isPresent ? AppColors.danger : AppColors.success,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Connection status badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSessionActive
                          ? (isPresent ? AppColors.success.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1))
                          : AppColors.mutedText.withValues(alpha: 0.1),
                      borderRadius: AppRadius.radiusXs,
                    ),
                    child: Text(
                      isSessionActive
                          ? (isPresent ? 'Connected' : 'Disconnected')
                          : 'Session ended',
                      style: AppTypography.caption.copyWith(
                        color: isSessionActive
                            ? (isPresent ? AppColors.success : AppColors.danger)
                            : AppColors.mutedText,
                      ),
                    ),
                  ),
                ],
              )
            : isPresent
                ? const Icon(AppIcons.signal, color: AppColors.success)
                : const Icon(AppIcons.signalOff, color: Colors.grey),
        tileColor: isPresent ? AppColors.success.withValues(alpha: 0.05) : null,
      ),
    );
  }
}