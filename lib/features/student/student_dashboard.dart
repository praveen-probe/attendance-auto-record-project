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
import '../../shared/widgets/connection_dot.dart';
import '../../shared/widgets/report_card.dart';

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

  @override
  void initState() {
    super.initState();
    _startTimetableCheck();
    _loadTodayStats();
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
    // Check every 30 seconds for timetable changes
    _timetableTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkTimetable();
    });
  }

  Future<void> _loadTodayStats() async {
    final authState = ref.read(authProvider);
    if (authState.uid == null) return;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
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

    // Now check if an active session exists for this zone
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
    if (_activeSession == null || _currentZone == null) return;
    final studentId = ref.read(authProvider).uid;
    if (studentId == null) return;

    if (kIsWeb || _simulateOnWeb) {
      _startSimulation(studentId);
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
          if (zoneId == _currentZone?.zoneId) {
            setState(() {
              _isConnected = true;
              _statusMessage = 'Connected to Class Session';
            });
            _presenceTrackerService.onZoneFound(
              sessionId: _activeSession!.sessionId,
              studentId: studentId,
            );
          }
        },
        onZoneLost: (zoneId) {
          if (zoneId == _currentZone?.zoneId) {
            setState(() {
              _isConnected = false;
              _statusMessage = 'Searching for class signal...';
            });
            _presenceTrackerService.onZoneLost(
              sessionId: _activeSession!.sessionId,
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
        _startSimulation(studentId);
      }
    }
  }

  void _startSimulation(String studentId) {
    _simulationTimer?.cancel();
    setState(() {
      _isScanning = true;
      _isConnected = true;
      _statusMessage = 'Connected to Simulated Session';
    });

    _presenceTrackerService.onZoneFound(
      sessionId: _activeSession!.sessionId,
      studentId: studentId,
    );

    // Simulate occasional connection drops or just maintain constant connection
    _simulationTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted && _isConnected) {
        setState(() {
          _isConnected = false;
          _statusMessage = 'Simulated Signal Loss...';
        });
        _presenceTrackerService.onZoneLost(
          sessionId: _activeSession!.sessionId,
          studentId: studentId,
        );

        Future.delayed(const Duration(seconds: 15), () {
          if (mounted && _isScanning) {
            setState(() {
              _isConnected = true;
              _statusMessage = 'Connected to Simulated Session (Reconnected)';
            });
            _presenceTrackerService.onZoneFound(
              sessionId: _activeSession!.sessionId,
              studentId: studentId,
            );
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
      appBar: AppBar(
        title: const Text('Student Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _checkTimetable();
              _loadTodayStats();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
              context.go('/login');
            },
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading profile: $err')),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('Profile details not found.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Banner
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Text(
                            profile.name.substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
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
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${profile.department ?? "N/A"} - Section ${profile.section ?? "N/A"}',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              Text(
                                'Roll No: ${profile.rollNo ?? "N/A"}',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Current class status block
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: _isConnected
                          ? Colors.green.withValues(alpha: 0.5)
                          : Colors.grey.withValues(alpha: 0.2),
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Automatic Attendance Scan',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            ConnectionDot(isConnected: _isConnected),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _statusMessage,
                          style: TextStyle(
                            fontSize: 15,
                            color: _isConnected ? Colors.green.shade700 : Colors.grey.shade700,
                            fontWeight: _isConnected ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                        if (_currentZone != null) ...[
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 8),
                          Text(
                            'Current Scheduled Class:',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Period ${_currentZone!.periodNo} (${_currentZone!.startTime} - ${_currentZone!.endTime})',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Assigned Teacher ID: ${_currentZone!.assignedTeacherId}',
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                          ),
                        ],
                        if (kIsWeb || _simulateOnWeb) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Checkbox(
                                value: _simulateOnWeb,
                                onChanged: (val) {
                                  setState(() {
                                    _simulateOnWeb = val ?? false;
                                  });
                                  if (_simulateOnWeb) {
                                    _startSimulation(profile.uid);
                                  } else {
                                    _stopScanning();
                                    _checkTimetable();
                                  }
                                },
                              ),
                              const Text('Enable Simulator Mode'),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Today\'s Attendance (Blocks)',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ReportCard(
                        title: 'Morning Block',
                        value: _todayPresentRate,
                        icon: Icons.brightness_5,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ReportCard(
                        title: 'Afternoon Block',
                        value: _todayAbsentRate,
                        icon: Icons.brightness_2,
                        color: Colors.blueGrey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                const Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.request_page, color: Colors.blue),
                    title: const Text('Request OD'),
                    subtitle: const Text('Apply for On Duty leave'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => context.push('/student/od-request'),
                  ),
                ),
                const SizedBox(height: 4),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.history, color: Colors.purple),
                    title: const Text('Attendance History'),
                    subtitle: const Text('View past attendance records'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => context.push('/student/history'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
