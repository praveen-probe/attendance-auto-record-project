import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/user.dart' as model_user;
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_dialogs.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _isEditing = false;
  String? _currentRole;
  String? _currentUid;
  model_user.User? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseService().getCurrentUid();
    if (uid != null) {
      setState(() => _currentUid = uid);
      await _loadUserData(uid);
    }
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final user = await FirebaseService().getUser(uid);
      if (user != null) {
        setState(() {
          _currentUser = user;
          _currentRole = user.role;
          _nameController.text = user.name;
          _emailController.text = user.email;
        });
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Unable to load profile. Please try again.', isError: true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _toggleEditing() {
    setState(() => _isEditing = !_isEditing);
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      final uid = _currentUid;
      final currentUser = _currentUser;
      if (uid == null || currentUser == null) return;

      final updatedUser = currentUser.copyWith(
        name: _nameController.text.trim(),
        email: _emailController.text.trim().toLowerCase(),
        status: 'active',
      );

      await FirebaseService().updateUser(updatedUser);

      if (mounted) {
        AppSnackbar.show(context, 'Profile updated successfully');
        setState(() => _isEditing = false);
        _loadProfile();
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Failed to update profile. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.check_circle : Icons.edit),
            tooltip: _isEditing ? 'Save' : 'Edit',
            onPressed: _toggleEditing,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Display-only profile header (always visible)
                    _ProfileCard(
                      name: _nameController.text.isNotEmpty ? _nameController.text : 'Profile Name',
                      email: _emailController.text.isNotEmpty ? _emailController.text : 'Profile Email',
                      role: _currentRole ?? 'student',
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Editable fields when editing
                    if (_isEditing)
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                    if (_isEditing) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Required'
                            : !v.contains('@')
                                ? 'Valid email required'
                                : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _saveProfile,
                              icon: const Icon(Icons.save, size: 18),
                              label: const Text('Save Changes'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextButton(
                              onPressed: _toggleEditing,
                              child: const Text('Cancel'),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      TextButton.icon(
                        onPressed: _toggleEditing,
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit Profile'),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final String name;
  final String email;
  final String role;

  const _ProfileCard({
    required this.name,
    required this.email,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusXl,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Icon(Icons.person, color: AppColors.primary, size: 40),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(name, style: AppTypography.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xs),
          Text(email, style: AppTypography.bodyMedium.copyWith(color: AppColors.mutedText), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('Role: $role', style: AppTypography.caption.copyWith(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}