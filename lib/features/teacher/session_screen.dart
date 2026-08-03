import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/zone.dart';
import '../../core/models/session.dart';
import '../../core/models/attendance_log.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ble_service.dart';
import '../../shared/widgets/connection_dot.dart';
import '../../shared/constants/app_icons.dart';

class SessionScreen extends ConsumerStatefulWidget {
  final String zoneId;

  const SessionScreen({super.key, required this.zoneId});

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  final BLEService _bleService = BLEService();
  bool _isSessionActive = false;
  Session? _currentSession;
  Zone? _zone;
  final List<AttendanceLog> _attendanceLogs = [];

  @override
  void initState() {
    super.initState();
    _loadZoneData();
    _loadCurrentSession();
  }

  @override
  void dispose() {
    _bleService.dispose();
    super.dispose();
  }

  Future<void> _loadZoneData() async {
    try {
      final zones = await FirebaseService().getZones().first;
      final zone = zones.firstWhere((z) => z.zoneId == widget.zoneId);
      if (mounted) {
        setState(() => _zone = zone);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading zone: $e')),
        );
      }
    }
  }

  Future<void> _loadCurrentSession() async {
    // Load active session for this zone
    // This would query Firestore for active sessions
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
        teacherId: 'current_teacher_id', // Would come from auth
      );

      setState(() {
        _isSessionActive = true;
        _currentSession = session;
      });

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

      // Flip the session to "completed". Attendance finalization used to
      // happen right here on the teacher's device, but it only ever had
      // placeholder data to work with (see git history / project report)
      // and silently never ran at all if the app crashed before this point.
      // finalizeSessionAttendance (Cloud Function, triggered on this exact
      // status transition) is now the single source of truth: it reads the
      // real presence data students' phones wrote to attendance_logs during
      // the session and computes present/absent/od from that.
      final endedSession = _currentSession!.copyWith(
        status: 'completed',
        endedAt: DateTime.now(),
      );
      await FirebaseService().updateSession(endedSession);

      setState(() {
        _isSessionActive = false;
        _currentSession = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session ended — finalizing attendance...')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error ending session: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_zone?.section ?? 'Loading...'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.settings),
            onPressed: () {
              // Navigate to settings
            },
          ),
        ],
      ),
      body: _zone == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _SessionHeader(
                  zone: _zone!,
                  isSessionActive: _isSessionActive,
                  onStartSession: _startSession,
                  onEndSession: _endSession,
                ),
                const Divider(height: 1),
                Expanded(
                  child: _AttendanceRoster(
                    zone: _zone!,
                    isSessionActive: _isSessionActive,
                    attendanceLogs: _attendanceLogs,
                  ),
                ),
              ],
            ),
    );
  }
}

class _SessionHeader extends StatelessWidget {
  final Zone zone;
  final bool isSessionActive;
  final VoidCallback onStartSession;
  final VoidCallback onEndSession;

  const _SessionHeader({
    required this.zone,
    required this.isSessionActive,
    required this.onStartSession,
    required this.onEndSession,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: isSessionActive ? Colors.green.shade50 : Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${zone.section} - Period ${zone.periodNo}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ConnectionDot(isConnected: isSessionActive),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${zone.dayOfWeek} | ${zone.startTime} - ${zone.endTime}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Total Students',
                  value: zone.studentWhitelist.length.toString(),
                  icon: AppIcons.people,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Present',
                  value: '0', // Would come from real-time data
                  icon: AppIcons.checkCircle,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Absent',
                  value: '0', // Would come from real-time data
                  icon: AppIcons.cancel,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceRoster extends StatelessWidget {
  final Zone zone;
  final bool isSessionActive;
  final List<AttendanceLog> attendanceLogs;

  const _AttendanceRoster({
    required this.zone,
    required this.isSessionActive,
    required this.attendanceLogs,
  });

  @override
  Widget build(BuildContext context) {
    if (!isSessionActive) {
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

    if (zone.studentWhitelist.isEmpty) {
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
              'No students whitelisted for this zone',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: zone.studentWhitelist.length,
      itemBuilder: (context, index) {
        final studentId = zone.studentWhitelist[index];
        return _StudentCard(
          studentId: studentId,
          isPresent: false, // Would come from real-time data
          isSessionActive: isSessionActive,
          onTogglePresence: () {
            // Manual override logic - would update attendance log
            // This is a placeholder for the actual implementation
          },
        );
      },
    );
  }
}

class _StudentCard extends StatelessWidget {
  final String studentId;
  final bool isPresent;
  final bool isSessionActive;
  final VoidCallback onTogglePresence;

  const _StudentCard({
    required this.studentId,
    required this.isPresent,
    required this.isSessionActive,
    required this.onTogglePresence,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isPresent ? Colors.green : Colors.grey.shade300,
          child: Icon(
            isPresent ? AppIcons.check : AppIcons.person,
            color: Colors.white,
          ),
        ),
        title: Text(studentId),
        subtitle: Text(isPresent ? 'Connected' : 'Not connected'),
        trailing: isSessionActive
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPresent)
                    const Icon(AppIcons.signal, color: Colors.green)
                  else
                    const Icon(AppIcons.signalOff, color: Colors.grey),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      isPresent ? AppIcons.close : AppIcons.checkCircle,
                      color: isPresent ? Colors.red : Colors.green,
                    ),
                    onPressed: onTogglePresence,
                    tooltip: isPresent ? 'Mark absent' : 'Mark present',
                  ),
                ],
              )
            : isPresent
                ? const Icon(AppIcons.signal, color: Colors.green)
                : const Icon(AppIcons.signalOff, color: Colors.grey),
        tileColor: isPresent ? Colors.green.shade50 : null,
      ),
    );
  }
}
