import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;

import '../../core/models/user.dart';
import '../../core/models/department.dart';
import '../../core/models/academic_structure.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_dialogs.dart';

enum RegistrationStep {
  role,
  student,
  teacher,
  admin,
}

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  RegistrationStep _step = RegistrationStep.role;
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Student fields
  String? _studentDepartment;
  String? _studentYear;
  String? _studentSection;
  final _studentNameController = TextEditingController();
  final _studentEmailController = TextEditingController();
  final _studentPasswordController = TextEditingController();
  final _studentRollNoController = TextEditingController();
  bool _studentHasIdCard = false;
  String? _studentIdCardStatus;

  // Manual entry fallbacks (used when reference data is empty)
  final _studentDepartmentManual = TextEditingController();
  final _studentYearManual = TextEditingController();
  final _studentSectionManual = TextEditingController();

  // Teacher fields
  String? _teacherDepartment;
  List<String> _teacherSections = [];
  List<String> _teacherSubjects = [];
  final _teacherNameController = TextEditingController();
  final _teacherEmailController = TextEditingController();
  final _teacherPasswordController = TextEditingController();
  final _teacherEmployeeIdController = TextEditingController();
  final _teacherSubjectsController = TextEditingController();
  bool _teacherHasIdCard = false;
  String? _teacherIdCardStatus;

  // Manual entry fallback for teacher department
  final _teacherDepartmentManual = TextEditingController();

  // Admin fields
  String? _adminCollegeRole;
  final _adminNameController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPasswordController = TextEditingController();
  bool _adminIsLoadingDepartments = false;
  List<Department> _adminDepartments = [];
  List<Section> _sections = [];
  List<AcademicYear> _years = [];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    if (_adminIsLoadingDepartments) return;
    setState(() => _adminIsLoadingDepartments = true);
    try {
      final results = await Future.wait([
        FirebaseService().getDepartments(),
        FirebaseService().getSections().first,
        FirebaseService().getAcademicYears().first,
      ]);
      if (mounted) {
        setState(() {
          _adminDepartments = results[0] as List<Department>;
          _sections = results[1] as List<Section>;
          _years = results[2] as List<AcademicYear>;
        });
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Unable to load data. You can type details manually.', isError: true);
    } finally {
      if (mounted) setState(() => _adminIsLoadingDepartments = false);
    }
  }

  @override
  void dispose() {
    _studentNameController.dispose();
    _studentEmailController.dispose();
    _studentPasswordController.dispose();
    _studentRollNoController.dispose();
    _studentDepartmentManual.dispose();
    _studentYearManual.dispose();
    _studentSectionManual.dispose();
    _teacherNameController.dispose();
    _teacherEmailController.dispose();
    _teacherPasswordController.dispose();
    _teacherEmployeeIdController.dispose();
    _teacherSubjectsController.dispose();
    _teacherDepartmentManual.dispose();
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _adminPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Register'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: _step == RegistrationStep.role ? _initializeData : null,
            tooltip: 'Refresh data',
          ),
        ],
      ),
      body: _buildRegistrationStep(),
    );
  }

  Widget _buildRegistrationStep() {
    switch (_step) {
      case RegistrationStep.role:
        return _buildRoleSelection();
      case RegistrationStep.student:
        return _buildStudentRegistration();
      case RegistrationStep.teacher:
        return _buildTeacherRegistration();
      case RegistrationStep.admin:
        return _buildAdminRegistration();
    }
  }

  Widget _buildRoleSelection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Your Role',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            _roleCard(
              icon: AppIcons.student,
              color: AppColors.studentColor,
              title: 'Student',
              description: 'Attend classes, track attendance, request OD',
              onTap: () => setState(() => _step = RegistrationStep.student),
            ),
            const SizedBox(height: AppSpacing.md),
            _roleCard(
              icon: AppIcons.teacher,
              color: AppColors.teacherColor,
              title: 'Teacher',
              description: 'Take classes, mark attendance, manage sessions',
              onTap: () => setState(() => _step = RegistrationStep.teacher),
            ),
            const SizedBox(height: AppSpacing.md),
            _roleCard(
              icon: AppIcons.admin,
              color: AppColors.accent,
              title: 'Administrator',
              description: 'Manage college operations, users, and data',
              onTap: () => setState(() => _step = RegistrationStep.admin),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Text(
              'All roles require basic profile information.\nID card photo is optional but recommended.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleCard({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: AppRadius.radiusLg,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: AppRadius.radiusLg,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: AppRadius.radiusMd,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.mutedText),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.mutedText),
          ],
        ),
      ),
    );
  }

  // ============ STUDENT REGISTRATION ============

  Widget _buildStudentRegistration() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Department selector (with manual fallback)
            _departmentDropdown(
              label: 'Department',
              value: _studentDepartment,
              departments: _adminDepartments,
              manualController: _studentDepartmentManual,
              onChanged: (v) => setState(() {
                _studentDepartment = v;
                _studentYear = null;
                _studentSection = null;
              }),
            ),
            const SizedBox(height: AppSpacing.md),

            // Year selector (dependent on department, with manual fallback)
            _yearDropdown(
              label: 'Year',
              value: _studentYear,
              years: _years,
              department: _studentDepartment,
              manualController: _studentYearManual,
              onChanged: (v) => setState(() {
                _studentYear = v;
                _studentSection = null;
              }),
            ),
            const SizedBox(height: AppSpacing.md),

            // Section selector (dependent on department + year, with manual fallback)
            _sectionDropdown(
              label: 'Section',
              value: _studentSection,
              sections: _sections,
              department: _studentDepartment,
              year: _studentYear,
              manualController: _studentSectionManual,
              onChanged: (v) => setState(() => _studentSection = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // Name
            TextFormField(
              controller: _studentNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Email
            TextFormField(
              controller: _studentEmailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                helperText: 'This will be your login username',
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (v) => v?.isEmpty ?? true ? 'Required' : !v!.contains('@') ? 'Valid email required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Password
            TextFormField(
              controller: _studentPasswordController,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
                helperText: 'Minimum 6 characters',
              ),
              obscureText: true,
              validator: (v) => v == null || v.length < 6 ? 'Minimum 6 characters' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Roll number
            TextFormField(
              controller: _studentRollNoController,
              decoration: const InputDecoration(
                labelText: 'Roll / Student ID (optional)',
                border: OutlineInputBorder(),
                helperText: 'Unique identifier for the student',
              ),
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: AppSpacing.md),

            // ID card photo - optional
            _idCardSection(
              hasIdCard: _studentHasIdCard,
              idCardStatus: _studentIdCardStatus,
              onToggle: (v) => setState(() => _studentHasIdCard = v),
              onUpload: _uploadIdCard,
            ),
            const SizedBox(height: AppSpacing.md),

            // Submit
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitStudentRegistration,
                      child: const Text('Complete Registration'),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  // ============ TEACHER REGISTRATION ============

  Widget _buildTeacherRegistration() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Department selector (with manual fallback)
            _departmentDropdown(
              label: 'Department',
              value: _teacherDepartment,
              departments: _adminDepartments,
              manualController: _teacherDepartmentManual,
              onChanged: (v) => setState(() {
                _teacherDepartment = v;
                _teacherSections = [];
              }),
            ),
            const SizedBox(height: AppSpacing.md),

            // Assigned Sections (multi-select)
            _sectionsMultiSelect(
              label: 'Assigned Sections',
              selected: _teacherSections,
              sections: _sections,
              department: _teacherDepartment,
              onChanged: (v) => setState(() => _teacherSections = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // Assigned Subjects
            _subjectsField(
              label: 'Assigned Subjects',
              subjects: _teacherSubjects,
              onChanged: (v) => setState(() => _teacherSubjects = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // Name
            TextFormField(
              controller: _teacherNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Email
            TextFormField(
              controller: _teacherEmailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                helperText: 'This will be your login username',
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (v) => v?.isEmpty ?? true ? 'Required' : !v!.contains('@') ? 'Valid email required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Password
            TextFormField(
              controller: _teacherPasswordController,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
                helperText: 'Minimum 6 characters',
              ),
              obscureText: true,
              validator: (v) => v == null || v.length < 6 ? 'Minimum 6 characters' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Employee ID
            TextFormField(
              controller: _teacherEmployeeIdController,
              decoration: const InputDecoration(
                labelText: 'Employee ID (optional)',
                border: OutlineInputBorder(),
                helperText: 'Unique identifier for the teacher',
              ),
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: AppSpacing.md),

            // ID card photo - optional
            _idCardSection(
              hasIdCard: _teacherHasIdCard,
              idCardStatus: _teacherIdCardStatus,
              onToggle: (v) => setState(() => _teacherHasIdCard = v),
              onUpload: _uploadIdCard,
            ),
            const SizedBox(height: AppSpacing.md),

            // Submit
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitTeacherRegistration,
                      child: const Text('Complete Registration'),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  // ============ ADMIN REGISTRATION ============

  Widget _buildAdminRegistration() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // College role dropdown - "Your role in this college"
            _collegeRoleDropdown(
              value: _adminCollegeRole,
              onChanged: (v) => setState(() => _adminCollegeRole = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // Name
            TextFormField(
              controller: _adminNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
              validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Email
            TextFormField(
              controller: _adminEmailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                helperText: 'This will be your login username',
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (v) => v?.isEmpty ?? true ? 'Required' : !v!.contains('@') ? 'Valid email required' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Password
            TextFormField(
              controller: _adminPasswordController,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
                helperText: 'Minimum 6 characters',
              ),
              obscureText: true,
              validator: (v) => v == null || v.length < 6 ? 'Minimum 6 characters' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // ID card photo - optional
            _idCardSection(
              hasIdCard: false,
              idCardStatus: null,
              onToggle: (_) {},
              onUpload: _uploadIdCard,
            ),
            const SizedBox(height: AppSpacing.md),

            // Submit
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitAdminRegistration,
                      child: const Text('Complete Registration'),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  // ============ HELPER WIDGETS ============

  Widget _departmentDropdown({
    required String label,
    required String? value,
    required List<Department> departments,
    required ValueChanged<String?> onChanged,
    TextEditingController? manualController,
  }) {
    // If no departments are configured, allow manual entry so registration
    // can always be completed.
    if (departments.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodyMedium),
          const SizedBox(height: AppSpacing.xs),
          TextFormField(
            controller: manualController,
            decoration: InputDecoration(
              labelText: 'Enter $label',
              border: const OutlineInputBorder(),
              helperText: 'No departments configured yet. Type the name.',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            onChanged: (v) => onChanged(v.trim()),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          ),
          isExpanded: true,
          validator: (v) => v == null ? 'Required' : null,
          onChanged: onChanged,
          items: departments.map((d) => DropdownMenuItem(
            value: d.name,
            child: Text(d.name),
          )).toList(),
        ),
      ],
    );
  }

  Widget _yearDropdown({
    required String label,
    required String? value,
    required List<AcademicYear> years,
    required String? department,
    required ValueChanged<String?> onChanged,
    TextEditingController? manualController,
  }) {
    // Filter years by department if available
    final filteredYears = department != null
        ? years.where((y) => y.department == null || y.department == department).toList()
        : years;

    // If no years are configured, allow manual entry.
    if (filteredYears.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodyMedium),
          const SizedBox(height: AppSpacing.xs),
          TextFormField(
            controller: manualController,
            decoration: InputDecoration(
              labelText: 'Enter $label',
              border: const OutlineInputBorder(),
              helperText: 'No years configured yet. Type e.g. 1, 2, 3 or "First Year".',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            onChanged: (v) => onChanged(v.trim()),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          ),
          isExpanded: true,
          validator: (v) => v == null ? 'Required' : null,
          onChanged: onChanged,
          items: filteredYears.map((y) => DropdownMenuItem(
            value: y.label,
            child: Text(y.label),
          )).toList(),
        ),
      ],
    );
  }

  Widget _sectionDropdown({
    required String label,
    required String? value,
    required List<Section> sections,
    required String? department,
    required String? year,
    required ValueChanged<String?> onChanged,
    TextEditingController? manualController,
  }) {
    // Filter sections by department and year
    final filteredSections = sections.where((s) {
      if (department != null && s.department != null && s.department != department) return false;
      if (year != null && s.year != null && s.year != year) return false;
      return true;
    }).toList();

    // If no sections are configured, allow manual entry.
    if (filteredSections.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodyMedium),
          const SizedBox(height: AppSpacing.xs),
          TextFormField(
            controller: manualController,
            decoration: InputDecoration(
              labelText: 'Enter $label',
              border: const OutlineInputBorder(),
              helperText: 'No sections configured yet. Type e.g. A, B or "Section A".',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            onChanged: (v) => onChanged(v.trim()),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          ),
          isExpanded: true,
          validator: (v) => v == null ? 'Required' : null,
          onChanged: onChanged,
          items: filteredSections.map((s) => DropdownMenuItem(
            value: s.label,
            child: Text('Section ${s.label}'),
          )).toList(),
        ),
      ],
    );
  }

  Widget _sectionsMultiSelect({
    required String label,
    required List<String> selected,
    required List<Section> sections,
    required String? department,
    required ValueChanged<List<String>> onChanged,
  }) {
    final filteredSections = department != null
        ? sections.where((s) => s.department == null || s.department == department).toList()
        : sections;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: filteredSections.map((s) {
            final isSelected = selected.contains(s.label);
            return FilterChip(
              label: Text('Section ${s.label}'),
              selected: isSelected,
              onSelected: (val) {
                final newList = List<String>.from(selected);
                if (val) {
                  if (!newList.contains(s.label)) newList.add(s.label);
                } else {
                  newList.remove(s.label);
                }
                onChanged(newList);
              },
            );
          }).toList(),
        ),
        if (filteredSections.isEmpty)
          Text(
            'No sections available for this department. Select a department first.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
          ),
      ],
    );
  }

  Widget _subjectsField({
    required String label,
    required List<String> subjects,
    required ValueChanged<List<String>> onChanged,
  }) {
    // Keep the controller's text in sync with the externally-managed subject
    // list (e.g. when the form is rebuilt after a department change) WITHOUT
    // recreating the controller or causing cursor jumps during typing.
    final currentItems = _teacherSubjectsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    bool needsSync = currentItems.length != subjects.length;
    if (!needsSync) {
      for (int i = 0; i < subjects.length; i++) {
        if (currentItems[i] != subjects[i]) {
          needsSync = true;
          break;
        }
      }
    }

    if (needsSync) {
      final newText = subjects.join(', ');
      _teacherSubjectsController.text = newText;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: _teacherSubjectsController,
          decoration: const InputDecoration(
            labelText: 'Subjects (comma-separated)',
            border: OutlineInputBorder(),
            helperText: 'e.g., Mathematics, Science, English',
          ),
          onChanged: (v) {
            onChanged(v.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList());
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Note: Subjects can be updated later by admin.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
        ),
      ],
    );
  }

  Widget _collegeRoleDropdown({
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your role in this college',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          ),
          isExpanded: true,
          validator: (v) => v == null ? 'Required' : null,
          hint: const Text('Select role'),
          items: const [
            DropdownMenuItem(value: 'principal', child: Text('Principal')),
            DropdownMenuItem(value: 'hod', child: Text('HOD')),
            DropdownMenuItem(value: 'academic_admin', child: Text('Academic Administrator')),
            DropdownMenuItem(value: 'attendance_admin', child: Text('Attendance Administrator')),
            DropdownMenuItem(value: 'system_admin', child: Text('System Administrator')),
            DropdownMenuItem(value: 'other', child: Text('Other')),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _idCardSection({
    required bool hasIdCard,
    required String? idCardStatus,
    required ValueChanged<bool> onToggle,
    required VoidCallback onUpload,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Transform.scale(
              scale: 0.9,
              child: Switch(
                value: hasIdCard,
                onChanged: onToggle,
                activeThumbColor: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text(
              'ID card photo',
              style: TextStyle(fontSize: 12),
            ),
            const Spacer(),
            TextButton(
              onPressed: onUpload,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
              child: const Text('Upload'),
            ),
          ],
        ),
        if (hasIdCard && idCardStatus != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Verification: $idCardStatus',
            style: TextStyle(fontSize: 10, color: AppColors.mutedText),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        const Text(
          'ID card photo is optional but recommended.',
          style: TextStyle(fontSize: 10, color: AppColors.mutedText),
        ),
      ],
    );
  }

  // ============ FORM SUBMISSION ============

  Future<void> _submitStudentRegistration() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      // 1. Create Firebase Auth account
      final credential = await auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _studentEmailController.text.trim(),
        password: _studentPasswordController.text,
      );

      final uid = credential.user?.uid;
      if (uid == null) throw Exception('Failed to create account');

      // Resolve department/year/section from dropdown or manual entry.
      final department = _studentDepartment ?? _studentDepartmentManual.text.trim();
      final year = _studentYear ?? _studentYearManual.text.trim();
      final section = _studentSection ?? _studentSectionManual.text.trim();

      // 2. Create Firestore profile
      final user = User(
        uid: uid,
        name: _studentNameController.text.trim(),
        email: _studentEmailController.text.trim().toLowerCase(),
        role: 'student',
        rollNo: _studentRollNoController.text.trim().isNotEmpty ? _studentRollNoController.text.trim() : null,
        rollNumber: _studentRollNoController.text.trim().isNotEmpty ? _studentRollNoController.text.trim() : null,
        department: department.isNotEmpty ? department : null,
        year: year.isNotEmpty ? year : null,
        section: section.isNotEmpty ? section : null,
        status: 'active',
        createdAt: DateTime.now(),
      );

      final userToSave = _studentHasIdCard
          ? user.copyWith(profileImage: 'id_card_pending')
          : user;

      await FirebaseService().createUser(uid, userToSave);

      // Sign out so the user can sign in cleanly with their new account.
      // (createUserWithEmailAndPassword auto-signs-in, which would otherwise
      // leave the app in a half-authenticated state before the profile is ready.)
      await auth.FirebaseAuth.instance.signOut();

      if (mounted) {
        AppSnackbar.show(context, 'Student registration successful! Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, 'Registration failed: ${_friendlyAuthError(e)}', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitTeacherRegistration() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      // 1. Create Firebase Auth account
      final credential = await auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _teacherEmailController.text.trim(),
        password: _teacherPasswordController.text,
      );

      final uid = credential.user?.uid;
      if (uid == null) throw Exception('Failed to create account');

      // Resolve department from dropdown or manual entry.
      final department = _teacherDepartment ?? _teacherDepartmentManual.text.trim();

      // 2. Create Firestore profile
      final user = User(
        uid: uid,
        name: _teacherNameController.text.trim(),
        email: _teacherEmailController.text.trim().toLowerCase(),
        role: 'teacher',
        employeeId: _teacherEmployeeIdController.text.trim().isNotEmpty ? _teacherEmployeeIdController.text.trim() : null,
        teacherId: _teacherEmployeeIdController.text.trim().isNotEmpty ? _teacherEmployeeIdController.text.trim() : null,
        department: department.isNotEmpty ? department : null,
        assignedSections: _teacherSections.isNotEmpty ? _teacherSections : null,
        assignedSubjects: _teacherSubjects.isNotEmpty ? _teacherSubjects : null,
        status: 'active',
        createdAt: DateTime.now(),
      );

      final userToSave = _teacherHasIdCard
          ? user.copyWith(profileImage: 'id_card_pending')
          : user;

      await FirebaseService().createUser(uid, userToSave);

      // Sign out so the user can sign in cleanly with their new account.
      await auth.FirebaseAuth.instance.signOut();

      if (mounted) {
        AppSnackbar.show(context, 'Teacher registration successful! Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, 'Registration failed: ${_friendlyAuthError(e)}', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitAdminRegistration() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      // 1. Create Firebase Auth account
      final credential = await auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _adminEmailController.text.trim(),
        password: _adminPasswordController.text,
      );

      final uid = credential.user?.uid;
      if (uid == null) throw Exception('Failed to create account');

      // 2. Create Firestore profile
      final user = User(
        uid: uid,
        name: _adminNameController.text.trim(),
        email: _adminEmailController.text.trim().toLowerCase(),
        role: 'admin',
        collegeRole: _adminCollegeRole,
        status: 'active',
        createdAt: DateTime.now(),
      );

      await FirebaseService().createUser(uid, user);

      // Sign out so the user can sign in cleanly with their new account.
      await auth.FirebaseAuth.instance.signOut();

      if (mounted) {
        AppSnackbar.show(context, 'Administrator registration successful! Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, 'Registration failed: ${_friendlyAuthError(e)}', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyAuthError(Object error) {
    if (error is auth.FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered. Please sign in instead.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'operation-not-allowed':
          return 'Email/password sign-up is not enabled. Contact administrator.';
        default:
          return error.message ?? 'Please try again.';
      }
    }
    return 'Please try again.';
  }

  // Placeholder for ID card upload - would integrate with Firebase Storage
  void _uploadIdCard() {
    if (mounted) AppSnackbar.show(context, 'ID card upload coming soon');
  }
}