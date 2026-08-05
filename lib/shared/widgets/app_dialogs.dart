import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../constants/app_typography.dart';
import '../constants/app_icons.dart';
import 'app_buttons.dart';

/// ConfirmationDialog - Generic confirmation dialog
class ConfirmationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback onConfirm;
  final Color? confirmColor;

  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onConfirm,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: AppRadius.shapeXxxl,
      title: Text(title, style: AppTypography.headlineSmall),
      content: Text(message, style: AppTypography.bodyMedium),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(cancelLabel, style: AppTypography.labelLarge.copyWith(color: AppColors.mutedText)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor ?? AppColors.primary,
            foregroundColor: Colors.white,
            shape: AppRadius.shapeLg,
          ),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

/// DeleteDialog - Confirmation dialog for destructive actions
class DeleteDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onDelete;

  const DeleteDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: AppRadius.shapeXxxl,
      title: Row(
        children: [
          const Icon(AppIcons.delete, color: AppColors.danger, size: 24),
          const SizedBox(width: AppSpacing.md),
          Text(title, style: AppTypography.headlineSmall),
        ],
      ),
      content: Text(message, style: AppTypography.bodyMedium),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: AppTypography.labelLarge.copyWith(color: AppColors.mutedText)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop();
            onDelete();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
            shape: AppRadius.shapeLg,
          ),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

/// SuccessDialog - Success confirmation dialog
class SuccessDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onDone;

  const SuccessDialog({
    super.key,
    required this.title,
    required this.message,
    this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: AppRadius.shapeXxxl,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: AppRadius.radiusXl,
            ),
            child: const Icon(AppIcons.checkCircle, color: AppColors.success, size: 32),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: AppTypography.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: AppTypography.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Done',
            onPressed: () {
              Navigator.of(context).pop();
              onDone?.call();
            },
          ),
        ],
      ),
    );
  }
}

/// AppSnackbar - Consistent snackbar helper
class AppSnackbar {
  AppSnackbar._();

  static void show(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError ? AppIcons.error : AppIcons.checkCircle,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? AppColors.danger : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: AppRadius.shapeLg,
        ),
      );
  }

  static void showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(AppIcons.info, color: Colors.white, size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: AppRadius.shapeLg,
        ),
      );
  }

  /// Shows a snackbar using a pre-captured ScaffoldMessenger
  /// Use this to avoid 'BuildContext across async gaps' warnings
  static void showWithMessenger(ScaffoldMessengerState messenger, String message, {bool isError = false}) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError ? AppIcons.error : AppIcons.checkCircle,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: isError ? AppColors.danger : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: AppRadius.shapeLg,
        ),
      );
  }
}