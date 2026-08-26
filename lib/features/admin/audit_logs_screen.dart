import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/audit_log.dart';
import '../../core/services/audit_log_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final auditLogsProvider = StreamProvider<List<AuditLog>>((ref) {
  return AuditLogService().getAuditLogs();
});

class AuditLogsScreen extends ConsumerStatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  ConsumerState<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends ConsumerState<AuditLogsScreen> {
  String _selectedAction = 'all';
  String _selectedTarget = 'all';

  static const _actions = [
    'all', 'login', 'register', 'attendance_override', 'zone_create',
    'zone_update', 'zone_delete', 'timetable_create', 'timetable_update',
    'timetable_delete', 'od_approve', 'od_reject', 'report_export',
    'user_create', 'user_update', 'user_delete', 'session_start', 'session_end',
  ];

  static const _targets = [
    'all', 'user', 'zone', 'session', 'timetable', 'report', 'od_request',
    'department', 'subject', 'classroom', 'attendance',
  ];

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(auditLogsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Audit Logs'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(auditLogsProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: logsAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading audit logs...'),
              error: (err, _) => ErrorState(
                message: 'Error loading audit logs: $err',
                onRetry: () => ref.invalidate(auditLogsProvider),
              ),
              data: (logs) {
                final filtered = logs.where((log) {
                  final actionMatch = _selectedAction == 'all' || log.action == _selectedAction;
                  final targetMatch = _selectedTarget == 'all' || log.targetType == _selectedTarget;
                  return actionMatch && targetMatch;
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    message: 'No audit logs found',
                    subtitle: 'Actions across the system will be recorded here',
                    icon: AppIcons.history,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _AuditLogCard(log: filtered[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: AppColors.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filter by action', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mutedText)),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _actions.map((action) {
                final isSelected = _selectedAction == action;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(action.replaceAll('_', ' ')),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedAction = action),
                    selectedColor: AppColors.primary.withValues(alpha: 0.1),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: isSelected ? AppColors.primary : AppColors.mutedText,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Filter by target', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mutedText)),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _targets.map((target) {
                final isSelected = _selectedTarget == target;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(target.replaceAll('_', ' ')),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedTarget = target),
                    selectedColor: AppColors.accent.withValues(alpha: 0.1),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color: isSelected ? AppColors.accent : AppColors.mutedText,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.accent : AppColors.border,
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

class _AuditLogCard extends StatelessWidget {
  final AuditLog log;
  const _AuditLogCard({required this.log});

  Color _actionColor(String action) {
    if (action.contains('delete')) return AppColors.danger;
    if (action.contains('create') || action.contains('register')) return AppColors.success;
    if (action.contains('update') || action.contains('override')) return AppColors.warning;
    if (action.contains('login') || action.contains('session')) return AppColors.primary;
    if (action.contains('export') || action.contains('approve')) return AppColors.accent;
    return AppColors.mutedText;
  }

  IconData _actionIcon(String action) {
    if (action.contains('delete')) return AppIcons.delete;
    if (action.contains('create') || action.contains('register')) return AppIcons.personAdd;
    if (action.contains('update') || action.contains('override')) return AppIcons.edit;
    if (action.contains('login')) return AppIcons.login;
    if (action.contains('session')) return AppIcons.playCircle;
    if (action.contains('export')) return AppIcons.assessment;
    if (action.contains('approve')) return AppIcons.approval;
    return AppIcons.history;
  }

  String _formatTime(DateTime? createdAt) {
    if (createdAt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = _actionColor(log.action);
    final icon = _actionIcon(log.action);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        log.action.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                    Text(
                      _formatTime(log.createdAt),
                      style: const TextStyle(fontSize: 11, color: AppColors.lightText),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${log.actorName} (${log.actorRole})',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.darkText),
                ),
                const SizedBox(height: 2),
                Text(
                  '${log.targetType.replaceAll('_', ' ')}: ${log.targetName ?? log.targetId}',
                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                if (log.details != null && log.details!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    log.details!,
                    style: const TextStyle(fontSize: 11, color: AppColors.lightText),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}