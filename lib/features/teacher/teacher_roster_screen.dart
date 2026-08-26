import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/models/zone.dart';
import '../../core/services/firebase_service.dart';
import '../auth/auth_notifier.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';

final teacherRosterProfileProvider = FutureProvider<model_user.User?>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.uid == null) return null;
  return FirebaseService().getUser(authState.uid!);
});

final teacherRosterZonesProvider = StreamProvider<List<Zone>>((ref) {
  final profileAsync = ref.watch(teacherRosterProfileProvider);
  return profileAsync.when(
    data: (user) {
      if (user == null) return Stream.value(<Zone>[]);
      return FirebaseService().getZones().map((zones) {
        return zones.where((zone) =>
          zone.assignedTeacherId == user.teacherId ||
          zone.assignedTeacherId == user.uid
        ).toList();
      });
    },
    loading: () => Stream.value(<Zone>[]),
    error: (_, __) => Stream.value(<Zone>[]),
  );
});

class TeacherRosterScreen extends ConsumerStatefulWidget {
  const TeacherRosterScreen({super.key});

  @override
  ConsumerState<TeacherRosterScreen> createState() => _TeacherRosterScreenState();
}

class _TeacherRosterScreenState extends ConsumerState<TeacherRosterScreen> {
  String? _selectedZoneId;
  List<model_user.User> _students = [];
  bool _isLoading = false;

  Future<void> _loadStudents(Zone zone) async {
    setState(() {
      _selectedZoneId = zone.zoneId;
      _isLoading = true;
    });

    try {
      final users = await FirebaseService().getUsersStream(
        roleFilter: 'student',
        departmentFilter: zone.department,
        limit: 200,
      ).first;

      // Filter by section and year
      final filtered = users.where((u) {
        if (zone.section.isNotEmpty && u.section != zone.section) return false;
        if (zone.year != null && u.year != null && u.year != zone.year) return false;
        return true;
      }).toList();

      if (mounted) {
        setState(() {
          _students = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading students: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final zonesAsync = ref.watch(teacherRosterZonesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Student Roster'),
      ),
      body: zonesAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading zones...'),
        error: (err, _) => ErrorState(
          message: 'Unable to load zones. Please try again.',
          onRetry: () => ref.invalidate(teacherRosterZonesProvider),
        ),
        data: (zones) {
          if (zones.isEmpty) {
            return const EmptyState(
              message: 'No assigned zones found',
              subtitle: 'Contact your administrator to assign zones',
              icon: AppIcons.location,
            );
          }

          return Column(
            children: [
              // Zone selector
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                color: AppColors.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Class', style: AppTypography.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedZoneId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
                      ),
                      isExpanded: true,
                      hint: const Text('Choose a class'),
                      items: zones.map((z) => DropdownMenuItem(
                        value: z.zoneId,
                        child: Text('Section ${z.section} - P${z.periodNo} (${z.subject ?? 'N/A'})'),
                      )).toList(),
                      onChanged: (v) {
                        final zone = zones.firstWhere((z) => z.zoneId == v);
                        _loadStudents(zone);
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Student list
              Expanded(
                child: _isLoading
                    ? const LoadingIndicator(message: 'Loading students...')
                    : _selectedZoneId == null
                        ? const EmptyState(
                            message: 'Select a class to view students',
                            icon: AppIcons.people,
                          )
                        : _students.isEmpty
                            ? const EmptyState(
                                message: 'No students found for this class',
                                subtitle: 'Students will appear here when registered',
                                icon: AppIcons.people,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                itemCount: _students.length,
                                itemBuilder: (context, index) {
                                  final student = _students[index];
                                  return _StudentRosterCard(student: student);
                                },
                              ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StudentRosterCard extends StatelessWidget {
  final model_user.User student;

  const _StudentRosterCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.radiusLg,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.studentColor.withValues(alpha: 0.1),
              borderRadius: AppRadius.radiusMd,
            ),
            child: Center(
              child: Text(
                student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
                style: AppTypography.titleSmall.copyWith(color: AppColors.studentColor),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.name, style: AppTypography.titleSmall),
                const SizedBox(height: 2),
                Text(
                  'Roll: ${student.rollNo ?? student.rollNumber ?? 'N/A'}',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
                ),
                if (student.department != null)
                  Text(
                    '${student.department}${student.year != null ? ' • Year ${student.year}' : ''}${student.section != null ? ' • Sec ${student.section}' : ''}',
                    style: AppTypography.mutedSmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}