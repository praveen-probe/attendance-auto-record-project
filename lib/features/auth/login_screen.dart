import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_notifier.dart';
import 'registration_screen.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_shadows.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_inputs.dart';
import '../../shared/widgets/app_dialogs.dart';

/// Premium, responsive login screen with auto-role detection.
///
/// Role selection happens before submitting the form; AuthNotifier uses the
/// selected role both to auto-create a missing Firestore profile and to
/// confirm the account is actually registered under that role. Navigation
/// after a successful login is NOT done here — `role_router.dart` redirects
/// automatically based on the resulting AuthState.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _RoleOption {
  final String id;
  final String label;
  final IconData icon;
  final String description;
  const _RoleOption(this.id, this.label, this.icon, this.description);
}

const List<_RoleOption> _roleOptions = [
  _RoleOption('student', 'Student', AppIcons.student, 'Access your classes and attendance'),
  _RoleOption('teacher', 'Teacher', AppIcons.teacher, 'Manage sessions and classes'),
  _RoleOption('admin', 'Admin', AppIcons.admin, 'Full system administration'),
];

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedRole = _roleOptions.first.id;

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email is required';
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  String? _validatePassword(String? value) {
    final trimmed = value ?? '';
    if (trimmed.isEmpty) return 'Password is required';
    if (trimmed.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  void _submit() {
    final isLoading = ref.read(authProvider).isLoading;
    if (isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    ref.read(authProvider.notifier).signInWithRole(
          email: _emailController.text,
          password: _passwordController.text,
          selectedRole: _selectedRole,
        );
  }

  /// Shows a "Forgot Password" dialog that works for all three roles
  /// (student, teacher, admin). The user enters their registered email and
  /// receives a Firebase password-reset link.
  void _showForgotPasswordDialog() {
    final resetEmailController = TextEditingController();
    final resetFormKey = GlobalKey<FormState>();
    var isSending = false;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> sendReset() async {
            if (isSending) return;
            if (!(resetFormKey.currentState?.validate() ?? false)) return;

            setDialogState(() => isSending = true);
            final error = await ref
                .read(authProvider.notifier)
                .sendPasswordResetEmail(resetEmailController.text);
            if (!dialogContext.mounted) return;

            if (error == null) {
              Navigator.of(dialogContext).pop();
              AppSnackbar.show(
                dialogContext,
                'Password reset link sent to ${resetEmailController.text.trim()}. '
                'Check your inbox.',
              );
            } else {
              setDialogState(() => isSending = false);
              AppSnackbar.show(dialogContext, error, isError: true);
            }
          }

          return AlertDialog(
            shape: AppRadius.shapeXxxl,
            title: const Text('Forgot Password', style: AppTypography.headlineSmall),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter your registered email address and we\'ll send you a '
                  'link to reset your password. This works for Student, '
                  'Teacher, and Admin accounts.',
                  style: AppTypography.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Form(
                  key: resetFormKey,
                  child: AppTextField(
                    controller: resetEmailController,
                    label: 'Email',
                    icon: AppIcons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: _validateEmail,
                    enabled: !isSending,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSending
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSending ? null : sendReset,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: AppRadius.shapeLg,
                ),
                child: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Send Reset Link'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.status == AuthStatus.error && next.errorMessage != null) {
        AppSnackbar.show(context, next.errorMessage!, isError: true);
      }
    });

    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.xxxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: AppSpacing.xxxl),
                      _buildCard(isLoading),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: AppRadius.radiusXxl,
            boxShadow: AppShadows.colored(AppColors.primary),
          ),
          child: const Icon(AppIcons.radar, color: Colors.white, size: 40),
        ),
        const SizedBox(height: AppSpacing.xl),
        const Text('REPOGENT', style: AppTypography.brandTitle),
        const SizedBox(height: AppSpacing.sm),
        const Text('Smart Proximity Attendance System', style: AppTypography.brandSubtitle),
      ],
    );
  }

  Widget _buildCard(bool isLoading) {
    return Container(
      padding: AppSpacing.cardPaddingLg,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXxxl,
        boxShadow: AppShadows.cardLg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sign in as', style: AppTypography.titleSmall),
            const SizedBox(height: AppSpacing.md),
            _buildRoleSelector(isLoading),
            const SizedBox(height: AppSpacing.xxl),
            AppTextField(
              controller: _emailController,
              label: 'Email',
              icon: AppIcons.email,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
              enabled: !isLoading,
            ),
            const SizedBox(height: AppSpacing.lg),
            PasswordField(
              controller: _passwordController,
              label: 'Password',
              validator: _validatePassword,
              enabled: !isLoading,
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: isLoading ? null : _showForgotPasswordDialog,
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(
              label: 'Sign In',
              icon: AppIcons.login,
              isLoading: isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildRegisterLink(),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleSelector(bool isLoading) {
    return Row(
      children: _roleOptions.map((option) {
        final selected = option.id == _selectedRole;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: option == _roleOptions.last ? 0 : AppSpacing.sm),
            child: GestureDetector(
              onTap: isLoading ? null : () => setState(() => _selectedRole = option.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent,
                  borderRadius: AppRadius.radiusLg,
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 1.6 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      option.icon,
                      color: selected ? AppColors.primary : AppColors.mutedText,
                      size: 22,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      option.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.primary : AppColors.mutedText,
                      ),
                    ),
                    Text(
                      option.description,
                      style: const TextStyle(
                        fontSize: 8,
                        color: AppColors.lightText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          "Don't have an account? ",
          style: TextStyle(fontSize: 14, color: AppColors.mutedText),
        ),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RegistrationScreen(),
              ),
            );
          },
          child: const Text(
            'Register',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}