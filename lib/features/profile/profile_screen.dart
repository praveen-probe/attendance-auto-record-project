import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/services/firebase_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';

final profileUserProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileUserProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.settings),
            onPressed: () {
              final role = authState.role;
              if (role == 'student') {
                context.push('/student/settings');
              } else if (role == 'teacher') {
                context.push('/teacher/settings');
              } else if (role == 'admin') {
                context.push('/admin/settings');
              }
            },
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading profile...'),
        error: (err, _) => ErrorState(
          message: 'Error loading profile: $err',
          onRetry: () => ref.invalidate(profileUserProvider),
        ),
        data: (profile) {
          if (profile == null) {
            return const ErrorState(message: 'Profile not found');
          }

          final roleColor = profile.role == 'student'
              ? AppColors.studentColor
              : profile.role == 'teacher'
                  ? AppColors.teacherColor
                  : AppColors.adminColor;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile header
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [roleColor, roleColor.withValues(alpha: 0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: roleColor.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Center(
                        child: Text(
                          profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                          style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      profile.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.email,
                      style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        profile.role[0].toUpperCase() + profile.role.substring(1),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Details section
              _SectionCard(
                title: 'Details',
                icon: AppIcons.person,
                children: [
                  _DetailRow(label: 'Department', value: profile.department ?? 'N/A'),
                  if (profile.role == 'student') ...[
                    _DetailRow(label: 'Year', value: profile.year ?? 'N/A'),
                    _DetailRow(label: 'Section', value: profile.section ?? 'N/A'),
                    _DetailRow(label: 'Roll Number', value: profile.rollNo ?? profile.rollNumber ?? 'N/A'),
                  ],
                  if (profile.role == 'teacher') ...[
                    _DetailRow(label: 'Teacher ID', value: profile.teacherId ?? 'N/A'),
                    _DetailRow(label: 'Employee ID', value: profile.employeeId ?? 'N/A'),
                  ],
                  if (profile.role == 'admin') ...[
                    _DetailRow(label: 'Admin ID', value: profile.adminId ?? 'N/A'),
                  ],
                  _DetailRow(label: 'Phone', value: profile.phone ?? 'N/A'),
                  _DetailRow(label: 'Status', value: profile.status),
                ],
              ),
              const SizedBox(height: 12),

              // Account section
              _SectionCard(
                title: 'Account',
                icon: AppIcons.shield,
                children: [
                  _DetailRow(label: 'User ID', value: profile.uid),
                  _DetailRow(label: 'Created', value: profile.createdAt != null
                      ? '${profile.createdAt!.day}/${profile.createdAt!.month}/${profile.createdAt!.year}'
                      : 'N/A'),
                ],
              ),
              const SizedBox(height: 12),

              // Logout button
              ElevatedButton.icon(
                onPressed: () async {
                  await ref.read(authProvider.notifier).signOut();
                },
                icon: const Icon(AppIcons.logout, size: 18),
                label: const Text('Logout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.darkText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.darkText),
            ),
          ),
        ],
      ),
    );
  }
}