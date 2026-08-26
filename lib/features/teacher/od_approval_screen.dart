import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/od_request.dart';
import '../../core/services/firebase_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/widgets/app_states.dart';

class ODApprovalScreen extends ConsumerStatefulWidget {
  const ODApprovalScreen({super.key});

  @override
  ConsumerState<ODApprovalScreen> createState() => _ODApprovalScreenState();
}

class _ODApprovalScreenState extends ConsumerState<ODApprovalScreen> {
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final teacherId = authState.uid;

    if (teacherId == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view OD requests')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('OD Requests'),
      ),
      body: StreamBuilder<List<ODRequest>>(
        stream: FirebaseService().getODRequestsByTeacher(teacherId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: 'Error loading OD requests',
              onRetry: () => setState(() {}),
            );
          }
          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return const EmptyState(
              message: 'No pending OD requests',
              subtitle: 'New requests will appear here',
              icon: AppIcons.inbox,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return _ODRequestCard(
                request: request,
                onApprove: () => _handleApproval(request, true, teacherId),
                onReject: () => _handleApproval(request, false, teacherId),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleApproval(ODRequest request, bool approved, String teacherId) async {
    try {
      final updatedRequest = request.copyWith(
        status: approved ? 'approved' : 'rejected',
        approvedBy: teacherId,
      );

      await FirebaseService().updateODRequest(updatedRequest);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approved ? 'OD request approved' : 'OD request rejected',
            ),
            backgroundColor: approved ? AppColors.success : AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}

class _ODRequestCard extends StatelessWidget {
  final ODRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ODRequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Student: ${request.studentId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                _StatusBadge(type: request.type),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Reason: ${request.reason}',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Description: ${request.description}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Requested: ${_formatDate(request.timestamp)}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(AppIcons.check),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(AppIcons.close),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _StatusBadge extends StatelessWidget {
  final String type;

  const _StatusBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final isFullDay = type == 'full_day';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isFullDay ? Colors.orange.shade100 : Colors.blue.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isFullDay ? 'Full Day' : 'Period',
        style: TextStyle(
          color: isFullDay ? Colors.orange.shade800 : Colors.blue.shade800,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}