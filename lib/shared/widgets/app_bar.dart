import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_typography.dart';
import '../constants/app_icons.dart';

/// CustomAppBar - Consistent app bar for all screens
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBackButton;
  final Color? backgroundColor;

  const CustomAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.showBackButton = false,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title, style: AppTypography.headlineSmall),
      backgroundColor: backgroundColor ?? Colors.white,
      foregroundColor: AppColors.darkText,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: true,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(AppIcons.back),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : leading,
      actions: actions,
    );
  }
}

/// SectionHeader - Section title with optional action
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  final IconData? icon;
  final Color? iconColor;

  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: iconColor ?? AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Text(title, style: AppTypography.headlineSmall),
        ),
        if (action != null) action!,
      ],
    );
  }
}

/// ScreenTitle - Large screen title for dashboards
class ScreenTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const ScreenTitle({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.headlineLarge),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle!, style: AppTypography.mutedMedium),
        ],
      ],
    );
  }
}

/// DashboardHeader - Header for dashboard screens
class DashboardHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  const DashboardHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.headlineLarge),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle!, style: AppTypography.mutedMedium),
              ],
            ],
          ),
        ),
        if (actions != null) ...actions!,
      ],
    );
  }
}