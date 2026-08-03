import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../../core/services/firebase_service.dart';
import '../../core/models/user.dart' as model;
import '../../core/utils/auth_error_mapper.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_shadows.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_buttons.dart';
import '../../shared/widgets/app_inputs.dart';
import '../../shared/widgets/app_dialogs.dart';

/// Premium Registration Screen with three role options:
/// Student, Teacher, Admin
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RoleOption {
  final String id;
  final String label;
  final IconData icon;
  final String description;
  const _RoleOption(this.id, this.label, this.icon, this.description);
}

const List<_RoleOption> _roleOptions = [
  _RoleOption('student', 'Student', AppIcons.student, 'Register as a student'),
  _RoleOption('teacher', 'Teacher', AppIcons.teacher, 'Register as a teacher'),
  _RoleOption('admin', 'Admin', AppIcons.admin, 'Register as an administrator'),
];

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _departmentController = TextEditingController();
  final _yearController = TextEditingController();
  final _sectionController = TextEditingController();
  final _rollNumberController = TextEditingController();
  final _teacherIdController = TextEditingController();
  final _adminIdController = TextEditingController();

  String _selectedRole = _roleOptions.first.id;
  bool _isLoading = false;

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _departmentController.dispose();
    _yearController.dispose();
    _sectionController.dispose();
    _rollNumberController.dispose();
    _teacherIdController.dispose();
    _adminIdController.dispose();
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

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != _passwordController.text) return 'Passwords do not match';
    return null;
  }

  String? _validateRequired(String? value, String fieldName) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$fieldName is required';
    return null;
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    try {
      // Create Firebase Auth account
      final credential = await auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        if (mounted) {
          AppSnackbar.show(context, 'Registration failed. Please try again.', isError: true);
        }
        return;
      }

      // Build user profile based on role
      final now = DateTime.now();
      model.User userProfile;

      switch (_selectedRole) {
        case 'student':
          userProfile = model.User(
            uid: firebaseUser.uid,
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            role: 'student',
            department: _departmentController.text.trim(),
            year: _yearController.text.trim(),
            section: _sectionController.text.trim(),
            rollNumber: _rollNumberController.text.trim(),
            rollNo: _rollNumberController.text.trim(),
            createdAt: now,
          );
          break;
        case 'teacher':
          userProfile = model.User(
            uid: firebaseUser.uid,
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            role: 'teacher',
            department: _departmentController.text.trim(),
            teacherId: _teacherIdController.text.trim(),
            employeeId: _teacherIdController.text.trim(),
            createdAt: now,
          );
          break;
        case 'admin':
          userProfile = model.User(
            uid: firebaseUser.uid,
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            role: 'admin',
            adminId: _adminIdController.text.trim(),
            createdAt: now,
          );
          break;
        default:
          userProfile = model.User(
            uid: firebaseUser.uid,
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            role: 'student',
            createdAt: now,
          );
      }

      // Save profile to Firestore
      await FirebaseService().createUser(firebaseUser.uid, userProfile);

      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackbar.show(context, 'Registration successful! Please sign in.');
        Navigator.of(context).pop();
      }
    } on auth.FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackbar.show(context, mapAuthErrorToMessage(e), isError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackbar.show(context, 'Registration failed: ${e.toString()}', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.xxxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: AppSpacing.xxl),
                      _buildCard(),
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
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: AppRadius.radiusXl,
            boxShadow: AppShadows.colored(AppColors.primary),
          ),
          child: const Icon(AppIcons.personAdd, color: Colors.white, size: 32),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Text('Create Account', style: AppTypography.displaySmall),
        const SizedBox(height: AppSpacing.sm),
        const Text('Register for the attendance system', style: AppTypography.brandSubtitle),
      ],
    );
  }

  Widget _buildCard() {
    return Container(
      padding: AppSpacing.cardPaddingLg,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXxl,
        boxShadow: AppShadows.cardLg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Register as', style: AppTypography.titleSmall),
            const SizedBox(height: AppSpacing.md),
            _buildRoleSelector(),
            const SizedBox(height: AppSpacing.xxl),
            AppTextField(
              controller: _nameController,
              label: 'Full Name',
              icon: AppIcons.person,
              validator: (v) => _validateRequired(v, 'Name'),
              enabled: !_isLoading,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _emailController,
              label: 'Email',
              icon: AppIcons.email,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
              enabled: !_isLoading,
            ),
            const SizedBox(height: AppSpacing.lg),
            PasswordField(
              controller: _passwordController,
              label: 'Password',
              validator: _validatePassword,
              enabled: !_isLoading,
            ),
            const SizedBox(height: AppSpacing.lg),
            PasswordField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              validator: _validateConfirmPassword,
              enabled: !_isLoading,
            ),
            // Role-specific fields
            if (_selectedRole == 'student') ..._buildStudentFields(),
            if (_selectedRole == 'teacher') ..._buildTeacherFields(),
            if (_selectedRole == 'admin') ..._buildAdminFields(),
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(
              label: 'Create Account',
              icon: AppIcons.personAdd,
              isLoading: _isLoading,
              onPressed: _register,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildLoginLink(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStudentFields() {
    return [
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        controller: _departmentController,
        label: 'Department',
        icon: AppIcons.business,
        validator: (v) => _validateRequired(v, 'Department'),
        enabled: !_isLoading,
      ),
      const SizedBox(height: AppSpacing.lg),
      Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: _yearController,
              label: 'Year',
              icon: AppIcons.numbers,
              validator: (v) => _validateRequired(v, 'Year'),
              enabled: !_isLoading,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: AppTextField(
              controller: _sectionController,
              label: 'Section',
              icon: AppIcons.group,
              validator: (v) => _validateRequired(v, 'Section'),
              enabled: !_isLoading,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        controller: _rollNumberController,
        label: 'Roll Number',
        icon: AppIcons.confirmationNumber,
        validator: (v) => _validateRequired(v, 'Roll Number'),
        enabled: !_isLoading,
      ),
    ];
  }

  List<Widget> _buildTeacherFields() {
    return [
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        controller: _departmentController,
        label: 'Department',
        icon: AppIcons.business,
        validator: (v) => _validateRequired(v, 'Department'),
        enabled: !_isLoading,
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        controller: _teacherIdController,
        label: 'Teacher ID',
        icon: AppIcons.badge,
        validator: (v) => _validateRequired(v, 'Teacher ID'),
        enabled: !_isLoading,
      ),
    ];
  }

  List<Widget> _buildAdminFields() {
    return [
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        controller: _adminIdController,
        label: 'Admin ID',
        icon: AppIcons.adminPanel,
        validator: (v) => _validateRequired(v, 'Admin ID'),
        enabled: !_isLoading,
      ),
    ];
  }

  Widget _buildRoleSelector() {
    return Row(
      children: _roleOptions.map((option) {
        final selected = option.id == _selectedRole;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: option == _roleOptions.last ? 0 : AppSpacing.sm),
            child: GestureDetector(
              onTap: _isLoading ? null : () => setState(() => _selectedRole = option.id),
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
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(fontSize: 14, color: AppColors.mutedText),
        ),
        GestureDetector(
          onTap: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text(
            'Sign In',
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