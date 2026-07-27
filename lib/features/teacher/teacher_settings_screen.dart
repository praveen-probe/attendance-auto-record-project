import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/notification_service.dart';
import '../auth/auth_notifier.dart';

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
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _SectionHeader(title: 'Notifications'),
          _SwitchTile(
            title: 'Push Notifications',
            subtitle: 'Receive attendance updates and reminders',
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() => _notificationsEnabled = value);
              _toggleNotifications(value);
            },
          ),
          _SwitchTile(
            title: 'Sound',
            subtitle: 'Play sound for notifications',
            value: _soundEnabled,
            onChanged: (value) {
              setState(() => _soundEnabled = value);
            },
          ),
          _SwitchTile(
            title: 'Vibration',
            subtitle: 'Vibrate for notifications',
            value: _vibrationEnabled,
            onChanged: (value) {
              setState(() => _vibrationEnabled = value);
            },
          ),
          const Divider(height: 32),
          _SectionHeader(title: 'Class Automation'),
          _SwitchTile(
            title: 'Auto Start Class',
            subtitle: 'Automatically start class when period begins',
            value: _autoStartClass,
            onChanged: (value) {
              setState(() => _autoStartClass = value);
            },
          ),
          _SwitchTile(
            title: 'Auto End Class',
            subtitle: 'Automatically end class when period ends',
            value: _autoEndClass,
            onChanged: (value) {
              setState(() => _autoEndClass = value);
            },
          ),
          const Divider(height: 32),
          _SectionHeader(title: 'Account'),
          _MenuTile(
            title: 'Edit Profile',
            icon: Icons.person,
            onTap: () {
              // Navigate to profile edit
            },
          ),
          _MenuTile(
            title: 'Change Password',
            icon: Icons.lock,
            onTap: () {
              // Navigate to password change
            },
          ),
          const Divider(height: 32),
          _SectionHeader(title: 'About'),
          _MenuTile(
            title: 'App Version',
            icon: Icons.info,
            trailing: '1.0.0',
            onTap: null,
          ),
          _MenuTile(
            title: 'Privacy Policy',
            icon: Icons.privacy_tip,
            onTap: () {
              // Show privacy policy
            },
          ),
          _MenuTile(
            title: 'Terms of Service',
            icon: Icons.description,
            onTap: () {
              // Show terms of service
            },
          ),
          const Divider(height: 32),
          _MenuTile(
            title: 'Sign Out',
            icon: Icons.logout,
            iconColor: Colors.red,
            textColor: Colors.red,
            onTap: () => _handleSignOut(),
          ),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => context.pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade600,
        ),
      ),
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
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _MenuTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? textColor;

  const _MenuTile({
    required this.title,
    required this.icon,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(
        title,
        style: TextStyle(color: textColor),
      ),
      trailing: trailing != null
          ? Text(
              trailing!,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            )
          : onTap != null
              ? const Icon(Icons.chevron_right)
              : null,
      onTap: onTap,
    );
  }
}
