import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/app_notification.dart';
import '../../core/services/firebase_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return Stream.value([]);
  return FirebaseService().getNotifications(authState.uid!);
});

final unreadCountProvider = StreamProvider<int>((ref) {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return Stream.value(0);
  return FirebaseService().getUnreadNotificationCount(authState.uid!);
});

class NotificationCenterScreen extends ConsumerWidget {
  const NotificationCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.check),
            tooltip: 'Mark all read',
            onPressed: () async {
              if (authState.uid == null) return;
              try {
                await FirebaseService().markAllNotificationsRead(authState.uid!);
                if (context.mounted) AppSnackbar.show(context, 'All notifications marked as read');
              } catch (e) {
                if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
              }
            },
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading notifications...'),
        error: (err, _) => ErrorState(
          message: 'Error loading notifications: $err',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              message: 'No notifications yet',
              subtitle: 'You will see attendance updates, announcements, and alerts here',
              icon: AppIcons.notifications,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _NotificationCard(
                notification: notification,
                onTap: () async {
                  if (!notification.read) {
                    await FirebaseService().markNotificationRead(notification.id);
                  }
                },
                onDelete: () async {
                  try {
                    await FirebaseService().deleteNotification(notification.id);
                    if (context.mounted) AppSnackbar.show(context, 'Notification deleted');
                  } catch (e) {
                    if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  Color _typeColor(String type) {
    switch (type) {
      case 'attendance':
        return AppColors.success;
      case 'od':
        return AppColors.warning;
      case 'announcement':
        return AppColors.primary;
      case 'alert':
      case 'escalation':
        return AppColors.danger;
      case 'session':
        return AppColors.accent;
      default:
        return AppColors.mutedText;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'attendance':
        return AppIcons.checkCircle;
      case 'od':
        return AppIcons.requestPage;
      case 'announcement':
        return AppIcons.info;
      case 'alert':
      case 'escalation':
        return AppIcons.warning;
      case 'session':
        return AppIcons.playCircle;
      default:
        return AppIcons.notifications;
    }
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
    final color = _typeColor(notification.type);
    final icon = _typeIcon(notification.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: notification.read ? AppColors.card : color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification.read ? AppColors.border.withValues(alpha: 0.5) : color.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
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
                            notification.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: notification.read ? FontWeight.w500 : FontWeight.bold,
                              color: AppColors.darkText,
                            ),
                          ),
                        ),
                        if (!notification.read) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatTime(notification.createdAt),
                      style: const TextStyle(fontSize: 11, color: AppColors.lightText),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.close, size: 18, color: AppColors.mutedText),
                onPressed: onDelete,
                tooltip: 'Delete',
              ),
            ],
          ),
        ),
      ),
    );
  }
}