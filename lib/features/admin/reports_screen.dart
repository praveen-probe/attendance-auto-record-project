import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/models/session.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final reportsSessionsProvider = StreamProvider<List<Session>>((ref) {
  return FirebaseService().getAllSessions();
});

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _reportType = 'daily';
  DateTime _selectedDate = DateTime.now();

  final _reportTypes = ['daily', 'weekly', 'monthly', 'semester'];

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(reportsSessionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(reportsSessionsProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Report type selector
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.card,
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: _reportTypes.map((type) => ButtonSegment(
                      value: type,
                      label: Text(type[0].toUpperCase() + type.substring(1)),
                    )).toList(),
                    selected: {_reportType},
                    onSelectionChanged: (selection) {
                      setState(() => _reportType = selection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
          // Date selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: AppColors.card,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(AppIcons.chevronLeft),
                  onPressed: () => _shiftDate(-1),
                ),
                Expanded(
                  child: Text(
                    _getDateLabel(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkText),
                  ),
                ),
                IconButton(
                  icon: const Icon(AppIcons.chevronRight),
                  onPressed: () => _shiftDate(1),
                ),
              ],
            ),
          ),
          // Report content
          Expanded(
            child: sessionsAsync.when(
              loading: () => const LoadingIndicator(message: 'Generating report...'),
              error: (err, _) => ErrorState(
                message: 'Error generating report: $err',
                onRetry: () => ref.invalidate(reportsSessionsProvider),
              ),
              data: (sessions) {
                final filtered = _filterSessions(sessions);
                if (filtered.isEmpty) {
                  return const EmptyState(
                    message: 'No sessions found for this period',
                    subtitle: 'Try a different date range',
                    icon: AppIcons.assessment,
                  );
                }

                final completed = filtered.where((s) => s.status == 'completed').toList();
                final totalPresent = completed.fold<int>(0, (sum, s) => sum + (s.presentCount ?? 0));
                final totalAbsent = completed.fold<int>(0, (sum, s) => sum + (s.absentCount ?? 0));
                final totalOD = completed.fold<int>(0, (sum, s) => sum + (s.odCount ?? 0));
                final totalStudents = totalPresent + totalAbsent + totalOD;
                final attendanceRate = totalStudents > 0 ? (totalPresent / totalStudents * 100) : 0.0;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Summary card
                    _SummaryCard(
                      totalSessions: filtered.length,
                      completedSessions: completed.length,
                      present: totalPresent,
                      absent: totalAbsent,
                      od: totalOD,
                      attendanceRate: attendanceRate,
                    ),
                    const SizedBox(height: 16),
                    // Session list
                    const Text(
                      'Session Details',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.darkText),
                    ),
                    const SizedBox(height: 8),
                    ...filtered.map((s) => _ReportSessionRow(session: s)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _shiftDate(int direction) {
    setState(() {
      switch (_reportType) {
        case 'daily':
          _selectedDate = _selectedDate.add(Duration(days: direction));
        case 'weekly':
          _selectedDate = _selectedDate.add(Duration(days: 7 * direction));
        case 'monthly':
          _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + direction, 1);
        case 'semester':
          _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + (6 * direction), 1);
      }
    });
  }

  String _getDateLabel() {
    switch (_reportType) {
      case 'daily':
        return DateFormat('EEEE, MMM d, yyyy').format(_selectedDate);
      case 'weekly':
        final start = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
        final end = start.add(const Duration(days: 6));
        return '${DateFormat('MMM d').format(start)} - ${DateFormat('MMM d, yyyy').format(end)}';
      case 'monthly':
        return DateFormat('MMMM yyyy').format(_selectedDate);
      case 'semester':
        return 'Semester ${_selectedDate.month <= 6 ? '1' : '2'} ${_selectedDate.year}';
      default:
        return '';
    }
  }

  List<Session> _filterSessions(List<Session> sessions) {
    switch (_reportType) {
      case 'daily':
        final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
        return sessions.where((s) => s.date == dateStr).toList();
      case 'weekly':
        final start = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
        final end = start.add(const Duration(days: 6));
        final startStr = DateFormat('yyyy-MM-dd').format(start);
        final endStr = DateFormat('yyyy-MM-dd').format(end);
        return sessions.where((s) => s.date.compareTo(startStr) >= 0 && s.date.compareTo(endStr) <= 0).toList();
      case 'monthly':
        return sessions.where((s) {
          final d = s.startedAt;
          return d.year == _selectedDate.year && d.month == _selectedDate.month;
        }).toList();
      case 'semester':
        final isFirstHalf = _selectedDate.month <= 6;
        return sessions.where((s) {
          final d = s.startedAt;
          final dIsFirstHalf = d.month <= 6;
          return d.year == _selectedDate.year && dIsFirstHalf == isFirstHalf;
        }).toList();
      default:
        return sessions;
    }
  }
}

class _SummaryCard extends StatelessWidget {
  final int totalSessions;
  final int completedSessions;
  final int present;
  final int absent;
  final int od;
  final double attendanceRate;

  const _SummaryCard({
    required this.totalSessions,
    required this.completedSessions,
    required this.present,
    required this.absent,
    required this.od,
    required this.attendanceRate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Report Summary',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _SummaryStat(label: 'Sessions', value: '$totalSessions'),
              const SizedBox(width: 12),
              _SummaryStat(label: 'Completed', value: '$completedSessions'),
              const SizedBox(width: 12),
              _SummaryStat(label: 'Attendance', value: '${attendanceRate.round()}%'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _SummaryStat(label: 'Present', value: '$present', color: Colors.white),
              const SizedBox(width: 12),
              _SummaryStat(label: 'Absent', value: '$absent', color: Colors.white70),
              const SizedBox(width: 12),
              _SummaryStat(label: 'OD', value: '$od', color: Colors.white.withValues(alpha: 0.8)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _SummaryStat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color ?? Colors.white),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: color ?? Colors.white.withValues(alpha: 0.85)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportSessionRow extends StatelessWidget {
  final Session session;

  const _ReportSessionRow({required this.session});

  @override
  Widget build(BuildContext context) {
    final present = session.presentCount ?? 0;
    final absent = session.absentCount ?? 0;
    final total = present + absent + (session.odCount ?? 0);
    final rate = total > 0 ? (present / total * 100).round() : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: session.status == 'completed' ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              session.status == 'completed' ? AppIcons.checkCircle : AppIcons.playCircle,
              color: session.status == 'completed' ? AppColors.success : AppColors.warning,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.subject ?? 'Session ${session.sessionId.substring(0, 6)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.darkText),
                ),
                Text(
                  '${DateFormat('MMM d, yyyy').format(session.startedAt)} | P: $present A: $absent OD: ${session.odCount ?? 0}',
                  style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: rate >= 75 ? AppColors.success.withValues(alpha: 0.1) : (rate >= 50 ? AppColors.warning.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$rate%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: rate >= 75 ? AppColors.success : (rate >= 50 ? AppColors.warning : AppColors.danger),
              ),
            ),
          ),
        ],
      ),
    );
  }
}