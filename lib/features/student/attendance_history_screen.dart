import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/services/firebase_service.dart';
import '../../core/services/attendance_computation_service.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';

class AttendanceHistoryScreen extends ConsumerStatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  ConsumerState<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends ConsumerState<AttendanceHistoryScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<String, dynamic>? _attendanceData;
  String? _currentStudentId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentStudentId();
    _selectedDay = _focusedDay;
    _loadAttendanceData();
  }

  Future<void> _loadCurrentStudentId() async {
    final uid = FirebaseService().getCurrentUid();
    if (uid != null) {
      setState(() => _currentStudentId = uid);
    }
  }

  Future<void> _loadAttendanceData() async {
    if (_selectedDay == null || _currentStudentId == null) return;

    setState(() => _isLoading = true);

    try {
      final service = AttendanceComputationService();
      final data = await service.computeHalfDayAttendance(
        studentId: _currentStudentId!,
        date: _selectedDay!.toIso8601String().split('T')[0],
      );

      if (mounted) {
        setState(() => _attendanceData = data);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: _loadAttendanceData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _CalendarHeader(
                  focusedDay: _focusedDay,
                  selectedDay: _selectedDay,
                  onDaySelected: _onDaySelected,
                ),
                const Divider(height: 1),
                if (_attendanceData != null)
                  _AttendanceSummary(data: _attendanceData!)
                else
                  const Expanded(
                    child: Center(child: Text('Tap a date to view attendance')),
                  ),
              ],
            ),
    );
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
    });
    _loadAttendanceData();
  }
}

class _CalendarHeader extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Function(DateTime, DateTime) onDaySelected;

  const _CalendarHeader({
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    return TableCalendar(
      firstDay: DateTime.utc(2024, 1, 1),
      lastDay: DateTime.utc(2030, 12, 31),
      focusedDay: focusedDay,
      selectedDayPredicate: (day) => isSameDay(day, selectedDay),
      onDaySelected: onDaySelected,
      calendarStyle: CalendarStyle(
        todayDecoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        selectedDecoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
      ),
      headerStyle: const HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
      ),
    );
  }

  bool isSameDay(DateTime day1, DateTime? day2) {
    if (day2 == null) return false;
    return day1.year == day2.year &&
        day1.month == day2.month &&
        day1.day == day2.day;
  }
}

class _AttendanceSummary extends StatelessWidget {
  final Map<String, dynamic> data;

  const _AttendanceSummary({required this.data});

  @override
  Widget build(BuildContext context) {
    final morningStatus = data['morningStatus'] ?? 'unknown';
    final afternoonStatus = data['afternoonStatus'] ?? 'unknown';
    final totalPresent = data['totalPresent'] ?? 0;
    final totalAbsent = data['totalAbsent'] ?? 0;
    final totalSessions = data['totalSessions'] ?? 0;
    final attendanceRate = data['attendanceRate'] ?? 0.0;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HalfDayCard(title: 'Morning Block', status: morningStatus, icon: AppIcons.sunny),
            const SizedBox(height: AppSpacing.md),
            _HalfDayCard(title: 'Afternoon Block', status: afternoonStatus, icon: AppIcons.twilight),
            const Spacer(),
            _OverallStatsCard(
              totalPresent: totalPresent,
              totalAbsent: totalAbsent,
              totalSessions: totalSessions,
              attendanceRate: attendanceRate,
            ),
          ],
        ),
      ),
    );
  }
}

class _HalfDayCard extends StatelessWidget {
  final String title;
  final String status;
  final IconData icon;

  const _HalfDayCard({required this.title, required this.status, required this.icon});

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(status);
    final statusText = _getStatusText(status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icon, size: 32, color: statusColor),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    statusText,
                    style: AppTypography.bodySmall.copyWith(color: statusColor, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: AppRadius.radiusLg,
              ),
              child: Text(
                status.toUpperCase(),
                style: AppTypography.caption.copyWith(color: statusColor, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'present':
        return AppColors.success;
      case 'absent':
        return AppColors.danger;
      case 'no_classes':
        return AppColors.mutedText;
      default:
        return AppColors.mutedText;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'present':
        return 'Present';
      case 'absent':
        return 'Absent';
      case 'no_classes':
        return 'No classes scheduled';
      default:
        return 'Status unknown';
    }
  }
}

class _OverallStatsCard extends StatelessWidget {
  final int totalPresent;
  final int totalAbsent;
  final int totalSessions;
  final double attendanceRate;

  const _OverallStatsCard({
    required this.totalPresent,
    required this.totalAbsent,
    required this.totalSessions,
    required this.attendanceRate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Overall Attendance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _StatItem(
                    label: 'This Month',
                    value: '${(attendanceRate * 100).round()}%',
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _StatItem(
                    label: 'This Semester',
                    value: totalSessions > 0 ? '${((totalPresent + totalAbsent) / totalSessions * 100).round()}%' : '0%',
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                _StatItem(label: 'Present', value: '$totalPresent', color: AppColors.success),
                const SizedBox(width: AppSpacing.md),
                _StatItem(label: 'Absent', value: '$totalAbsent', color: AppColors.danger),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: AppRadius.radiusLg,
        ),
        child: Column(
          children: [
            Text(value, style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: AppSpacing.xs),
            Text(label, style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText)),
          ],
        ),
      ),
    );
  }
}