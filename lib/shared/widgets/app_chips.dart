import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../constants/app_icons.dart';

/// StatusChip - Generic status chip
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadius.radiusSm,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// BLEStatusChip - BLE connection status chip
class BLEStatusChip extends StatelessWidget {
  final bool isConnected;
  final bool isScanning;

  const BLEStatusChip({
    super.key,
    required this.isConnected,
    required this.isScanning,
  });

  @override
  Widget build(BuildContext context) {
    final color = isConnected
        ? AppColors.bleConnected
        : (isScanning ? AppColors.bleScanning : AppColors.bleDisconnected);
    final label = isConnected ? 'Connected' : (isScanning ? 'Scanning' : 'Disconnected');
    final icon = isConnected
        ? AppIcons.bluetoothConnected
        : (isScanning ? AppIcons.bluetoothSearching : AppIcons.bluetoothDisabled);

    return StatusChip(label: label, color: color, icon: icon);
  }
}

/// AttendanceStatusChip - Attendance status chip
class AttendanceStatusChip extends StatelessWidget {
  final String status;

  const AttendanceStatusChip({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      'present' => (AppColors.success, AppIcons.checkCircle),
      'absent' => (AppColors.danger, AppIcons.cancel),
      'od' => (AppColors.warning, AppIcons.approval),
      'no_classes' => (AppColors.lightText, AppIcons.calendar),
      _ => (AppColors.mutedText, AppIcons.info),
    };

    return StatusChip(label: status.toUpperCase(), color: color, icon: icon);
  }
}

/// RoleChip - User role chip
class RoleChip extends StatelessWidget {
  final String role;

  const RoleChip({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (role) {
      'student' => (AppColors.studentColor, AppIcons.student),
      'teacher' => (AppColors.teacherColor, AppIcons.teacher),
      'admin' => (AppColors.adminColor, AppIcons.admin),
      _ => (AppColors.mutedText, AppIcons.person),
    };

    return StatusChip(
      label: role[0].toUpperCase() + role.substring(1),
      color: color,
      icon: icon,
    );
  }
}