import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/models/session.dart';
import '../../core/models/attendance_log.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final analyticsSessionsProvider = StreamProvider<List<Session>>((ref) {
  return FirebaseService().getAllSessions();
});

final analyticsLogsProvider = StreamProvider<List<AttendanceLog>>((ref) {
  return FirebaseService().getAttendanceLogsByStudentAll('all');
});

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(analyticsSessionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(analyticsSessionsProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: sessionsAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading analytics...'),
        error: (err, _) => ErrorState(
          message: 'Error loading analytics: $err',
          onRetry: () => ref.invalidate(analyticsSessionsProvider),
        ),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const EmptyState(
              message: 'No analytics data available',
              subtitle: 'Sessions will appear here once classes are conducted',
              icon: AppIcons.analytics,
            );
          }

          // Compute analytics
          final completedSessions = sessions.where((s) => s.status == 'completed').toList();
          final activeSessions = sessions.where((s) => s.status == 'active').toList();
          final totalSessions = sessions.length;
          final totalPresent = completedSessions.fold<int>(0, (sum, s) => sum + (s.presentCount ?? 0));
          final totalAbsent = completedSessions.fold<int>(0, (sum, s) => sum + (s.absentCount ?? 0));
          final totalOD = completedSessions.fold<int>(0, (sum, s) => sum + (s.odCount ?? 0));
          final totalStudents = totalPresent + totalAbsent + totalOD;
          final attendanceRate = totalStudents > 0 ? (totalPresent / totalStudents * 100) : 0.0;
          final completionRate = totalSessions > 0 ? (completedSessions.length / totalSessions * 100) : 0.0;

          // Monthly trend data
          final monthlyData = _computeMonthlyTrend(completedSessions);

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(analyticsSessionsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                // Key metrics row
                Row(
                  children: [
                    _MetricCard(
                      title: 'Attendance %',
                      value: '${attendanceRate.round()}%',
                      icon: AppIcons.trendingUp,
                      color: AppColors.success,
                      gradient: AppColors.successGradient,
                    ),
                    const SizedBox(width: 12),
                    _MetricCard(
                      title: 'Completion %',
                      value: '${completionRate.round()}%',
                      icon: AppIcons.checkCircle,
                      color: AppColors.primary,
                      gradient: AppColors.primaryGradient,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MetricCard(
                      title: 'Total Sessions',
                      value: '$totalSessions',
                      icon: AppIcons.playCircle,
                      color: AppColors.accent,
                      gradient: AppColors.accentGradient,
                    ),
                    const SizedBox(width: 12),
                    _MetricCard(
                      title: 'Active Now',
                      value: '${activeSessions.length}',
                      icon: AppIcons.sensors,
                      color: AppColors.warning,
                      gradient: AppColors.warningGradient,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Attendance breakdown
                _SectionTitle(title: 'Attendance Breakdown', icon: AppIcons.assessment),
                const SizedBox(height: 12),
                _AttendanceBreakdownCard(
                  present: totalPresent,
                  absent: totalAbsent,
                  od: totalOD,
                ),
                const SizedBox(height: 20),

                // Monthly trend
                _SectionTitle(title: 'Monthly Trend', icon: AppIcons.barChart),
                const SizedBox(height: 12),
                _MonthlyTrendCard(data: monthlyData),
                const SizedBox(height: 20),

                // Session stats
                _SectionTitle(title: 'Session Statistics', icon: AppIcons.history),
                const SizedBox(height: 12),
                _SessionStatsCard(sessions: completedSessions),
              ],
            ),
          );
        },
      ),
    );
  }

  Map<String, double> _computeMonthlyTrend(List<Session> sessions) {
    final result = <String, double>{};
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('MMM').format(month);
      final monthSessions = sessions.where((s) {
        final d = s.startedAt;
        return d.year == month.year && d.month == month.month;
      }).toList();
      final present = monthSessions.fold<int>(0, (sum, s) => sum + (s.presentCount ?? 0));
      final total = monthSessions.fold<int>(0, (sum, s) => sum + (s.presentCount ?? 0) + (s.absentCount ?? 0) + (s.odCount ?? 0));
      result[key] = total > 0 ? (present / total * 100) : 0.0;
    }
    return result;
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.darkText),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final LinearGradient gradient;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const Spacer(),
                Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 4),
            Text(title, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
          ],
        ),
      ),
    );
  }
}

class _AttendanceBreakdownCard extends StatelessWidget {
  final int present;
  final int absent;
  final int od;

  const _AttendanceBreakdownCard({
    required this.present,
    required this.absent,
    required this.od,
  });

  @override
  Widget build(BuildContext context) {
    final total = present + absent + od;
    final presentPct = total > 0 ? present / total : 0.0;
    final absentPct = total > 0 ? absent / total : 0.0;
    final odPct = total > 0 ? od / total : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stacked bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 16,
              child: Row(
                children: [
                  if (presentPct > 0)
                    Expanded(
                      flex: (presentPct * 1000).round(),
                      child: Container(color: AppColors.success),
                    ),
                  if (absentPct > 0)
                    Expanded(
                      flex: (absentPct * 1000).round(),
                      child: Container(color: AppColors.danger),
                    ),
                  if (odPct > 0)
                    Expanded(
                      flex: (odPct * 1000).round(),
                      child: Container(color: AppColors.warning),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _LegendRow(color: AppColors.success, label: 'Present', value: present, pct: presentPct),
          const SizedBox(height: 8),
          _LegendRow(color: AppColors.danger, label: 'Absent', value: absent, pct: absentPct),
          const SizedBox(height: 8),
          _LegendRow(color: AppColors.warning, label: 'OD', value: od, pct: odPct),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  final double pct;

  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
    required this.pct,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.mutedText)),
        const Spacer(),
        Text('$value', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkText)),
        const SizedBox(width: 8),
        SizedBox(
          width: 48,
          child: Text(
            '${(pct * 100).round()}%',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ],
    );
  }
}

class _MonthlyTrendCard extends StatelessWidget {
  final Map<String, double> data;

  const _MonthlyTrendCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxValue = data.values.fold<double>(0, (max, v) => v > max ? v : max);
    final safeMax = maxValue > 0 ? maxValue : 100.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.entries.map((entry) {
                final height = (entry.value / safeMax * 120).clamp(4.0, 120.0);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${entry.value.round()}%',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.mutedText),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.key,
                          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionStatsCard extends StatelessWidget {
  final List<Session> sessions;

  const _SessionStatsCard({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final sorted = [...sessions]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final recent = sorted.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recent.isEmpty)
            const Text('No completed sessions yet', style: TextStyle(color: AppColors.mutedText))
          else
            ...recent.map((s) => _SessionRow(session: s)),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  final Session session;

  const _SessionRow({required this.session});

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
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(AppIcons.playCircle, color: AppColors.primary, size: 18),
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
                  DateFormat('MMM d, yyyy').format(session.startedAt),
                  style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                ),
              ],
            ),
          ),
          Text(
            '$rate%',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: rate >= 75 ? AppColors.success : (rate >= 50 ? AppColors.warning : AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}