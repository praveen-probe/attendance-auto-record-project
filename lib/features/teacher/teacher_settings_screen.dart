import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/notification_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_shadows.dart';
import '../../shared/widgets/app_dialogs.dart';

class TeacherSettingsScreen extends ConsumerStatefulWidget {
  const TeacherSettingsScreen({super.key});

  @override
  ConsumerState<TeacherSettingsScreen> createState() => _TeacherSettingsScreenState();
}

class _TeacherSettingsScreenState extends ConsumerState<TeacherSettingsScreen> {
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _autoStartClass = false;
  bool _autoEndClass = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        children: [
          _SectionHeader(title: 'Notifications'),
          _SettingsCard(
            child: Column(
              children: [
                _SwitchTile(
                  title: 'Push Notifications',
                  subtitle: 'Receive attendance updates and reminders',
                  value: _notificationsEnabled,
                  onChanged: (value) {
                    setState(() => _notificationsEnabled = value);
                    _toggleNotifications(value);
                  },
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _SwitchTile(
                  title: 'Sound',
                  subtitle: 'Play sound for notifications',
                  value: _soundEnabled,
                  onChanged: (value) => setState(() => _soundEnabled = value),
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _SwitchTile(
                  title: 'Vibration',
                  subtitle: 'Vibrate for notifications',
                  value: _vibrationEnabled,
                  onChanged: (value) => setState(() => _vibrationEnabled = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _SectionHeader(title: 'Class Automation'),
          _SettingsCard(
            child: Column(
              children: [
                _SwitchTile(
                  title: 'Auto Start Class',
                  subtitle: 'Automatically start class when period begins',
                  value: _autoStartClass,
                  onChanged: (value) => setState(() => _autoStartClass = value),
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _SwitchTile(
                  title: 'Auto End Class',
                  subtitle: 'Automatically end class when period ends',
                  value: _autoEndClass,
                  onChanged: (value) => setState(() => _autoEndClass = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _SectionHeader(title: 'Account'),
          _SettingsCard(
            child: Column(
              children: [
                _MenuTile(
                  title: 'Edit Profile',
                  icon: AppIcons.person,
                  onTap: () {
                    // Navigate to profile edit
                  },
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _MenuTile(
                  title: 'Change Password',
                  icon: AppIcons.lock,
                  onTap: () {
                    // Navigate to password change
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          _SectionHeader(title: 'About'),
          _SettingsCard(
            child: Column(
              children: [
                _MenuTile(
                  title: 'App Version',
                  icon: AppIcons.info,
                  trailing: '1.0.0',
                  onTap: null,
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _MenuTile(
                  title: 'Privacy Policy',
                  icon: AppIcons.privacyTip,
                  onTap: () {
                    // Show privacy policy
                  },
                ),
                const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                _MenuTile(
                  title: 'Terms of Service',
                  icon: AppIcons.description,
                  onTap: () {
                    // Show terms of service
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _handleSignOut,
                icon: const Icon(AppIcons.logout, size: 18),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  shape: AppRadius.shapeLg,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }

  Future<void> _toggleNotifications(bool enabled) async {
    try {
      final notificationService = NotificationService();
      if (enabled) {
        await notificationService.initialize();
        // Subscribe to teacher-specific topics
        await notificationService.subscribeToTopic('teacher_notifications');
        await notificationService.subscribeToTopic('od_requests');
      } else {
        // Unsubscribe from topics
        await notificationService.unsubscribeFromTopic('teacher_notifications');
        await notificationService.unsubscribeFromTopic('od_requests');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, 'Error: $e', isError: true);
      }
    }
  }

  Future<void> _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: AppRadius.shapeXxxl,
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => context.pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authProvider.notifier).signOut();
      if (mounted) context.go('/login');
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
      child: Text(
        title,
        style: AppTypography.labelMedium.copyWith(letterSpacing: 0.5),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;

  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        boxShadow: AppShadows.subtle,
      ),
      child: child,
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title, style: AppTypography.titleSmall),
      subtitle: Text(subtitle, style: AppTypography.bodySmall),
      value: value,
      onChanged: onChanged,
      activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      shape: AppRadius.shapeMd,
    );
  }
}

class _MenuTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? trailing;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.title,
    required this.icon,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: AppRadius.radiusSm,
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title, style: AppTypography.titleSmall),
      trailing: trailing != null
          ? Text(
              trailing!,
              style: AppTypography.bodySmall,
            )
          : onTap != null
              ? const Icon(AppIcons.chevronRight, color: AppColors.mutedText, size: 20)
              : null,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: AppRadius.shapeMd,
    );
  }
}