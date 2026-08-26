import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../constants/app_typography.dart';
import '../constants/app_icons.dart';

/// ResponsiveGrid - Switches column count based on screen width.
///
///   <600    -> [mobileColumns]  (default 2)
///   600-1024 -> [tabletColumns] (default 2)
///   >1024   -> [desktopColumns] (default 4)
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;
  final double spacing;
  final double runSpacing;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.mobileColumns = 2,
    this.tabletColumns = 2,
    this.desktopColumns = 4,
    this.spacing = AppSpacing.md,
    this.runSpacing = AppSpacing.md,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1024
        ? desktopColumns
        : (width >= 600 ? tabletColumns : mobileColumns);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children.map((child) {
            final cellWidth =
                (constraints.maxWidth - (spacing * (columns - 1))) / columns;
            return SizedBox(width: cellWidth, child: child);
          }).toList(),
        );
      },
    );
  }
}

/// CompactStatCard - Medium-sized, neutral stat card (no heavy gradient).
///
/// Layout: [ICON]  VALUE  [TITLE]  [optional action]
class CompactStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;

  const CompactStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusLg,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: AppRadius.radiusMd,
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const Spacer(),
              Text(
                value,
                style: AppTypography.headlineSmall.copyWith(color: AppColors.darkText),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppTypography.titleSmall),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle!, style: AppTypography.mutedSmall),
          ],
        ],
      ),
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusLg,
        child: card,
      ),
    );
  }
}

/// StatusBadge - Small reusable status badge.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  /// PRESENT / ABSENT / LATE / OD / ACTIVE / DISCONNECTED helpers
  factory StatusBadge.present() =>
      StatusBadge(label: 'Present', color: AppColors.success, icon: AppIcons.checkCircle);
  factory StatusBadge.absent() =>
      StatusBadge(label: 'Absent', color: AppColors.danger, icon: AppIcons.cancel);
  factory StatusBadge.late() =>
      StatusBadge(label: 'Late', color: AppColors.warning, icon: AppIcons.warning);
  factory StatusBadge.od() =>
      StatusBadge(label: 'OD', color: AppColors.premiumPurple, icon: AppIcons.approval);
  factory StatusBadge.active() =>
      StatusBadge(label: 'Active', color: AppColors.primary, icon: AppIcons.checkCircle);
  factory StatusBadge.disconnected() =>
      StatusBadge(label: 'Disconnected', color: AppColors.danger, icon: AppIcons.signalOff);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadius.radiusXs,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// QuickAction - Compact tappable action (icon + label).
class QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final int? badgeCount;

  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.radiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusLg,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: AppRadius.radiusMd,
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    label,
                    style: AppTypography.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              if (badgeCount != null && badgeCount! > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ProfileHeader - Compact profile header for dashboards.
class ProfileHeader extends StatelessWidget {
  final String name;
  final String subtitle;
  final String roleLabel;
  final IconData roleIcon;
  final Color color;
  final String? avatarText;
  final VoidCallback? onTap;

  const ProfileHeader({
    super.key,
    required this.name,
    required this.subtitle,
    required this.roleLabel,
    required this.roleIcon,
    required this.color,
    this.avatarText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: AppRadius.radiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusLg,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: AppRadius.radiusMd,
                ),
                child: Center(
                  child: avatarText != null
                      ? Text(
                          avatarText!,
                          style: AppTypography.headlineSmall.copyWith(color: color),
                        )
                      : Icon(roleIcon, color: color, size: 22),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              StatusBadge(label: roleLabel, color: color, icon: roleIcon),
            ],
          ),
        ),
      ),
    );
  }
}