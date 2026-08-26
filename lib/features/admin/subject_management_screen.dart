import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/subject.dart';
import '../../core/models/department.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final subjectManagementProvider = StreamProvider<List<Subject>>((ref) {
  return FirebaseService().getSubjects();
});

final subjectDepartmentsProvider = StreamProvider<List<Department>>((ref) {
  return FirebaseService().getDepartmentsStream();
});

final subjectTeachersProvider = StreamProvider<List<model_user.User>>((ref) {
  return FirebaseService().getUsersStream(roleFilter: 'teacher', limit: 200);
});

class SubjectManagementScreen extends ConsumerStatefulWidget {
  const SubjectManagementScreen({super.key});

  @override
  ConsumerState<SubjectManagementScreen> createState() => _SubjectManagementScreenState();
}

class _SubjectManagementScreenState extends ConsumerState<SubjectManagementScreen> {
  String _searchQuery = '';
  String _departmentFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectManagementProvider);
    final departmentsAsync = ref.watch(subjectDepartmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Subject Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(subjectManagementProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search + filter bar
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            color: AppColors.card,
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search subjects by name or code...',
                    prefixIcon: const Icon(AppIcons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.radiusLg,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _FilterDropdown(
                        label: 'Department',
                        value: _departmentFilter,
                        items: ['all', ...(departmentsAsync.value ?? []).map((d) => d.name)],
                        onChanged: (v) => setState(() => _departmentFilter = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Subject list
          Expanded(
            child: subjectsAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading subjects...'),
              error: (err, _) => ErrorState(
                message: 'Unable to load subjects. Please try again.',
                onRetry: () => ref.invalidate(subjectManagementProvider),
              ),
              data: (subjects) {
                final filtered = subjects.where((s) {
                  final deptMatch = _departmentFilter == 'all' || s.department == _departmentFilter;
                  final query = _searchQuery.toLowerCase();
                  final searchMatch = query.isEmpty ||
                      s.name.toLowerCase().contains(query) ||
                      s.code.toLowerCase().contains(query);
                  return deptMatch && searchMatch;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    message: 'No subjects found',
                    subtitle: _searchQuery.isNotEmpty || _departmentFilter != 'all'
                        ? 'Try adjusting your filters'
                        : 'Create a subject to get started',
                    icon: AppIcons.book,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final subject = filtered[index];
                    return _SubjectCard(
                      subject: subject,
                      onEdit: () => _showSubjectDialog(context, subject),
                      onDelete: () => _deleteSubject(context, subject),
                      onToggleStatus: () => _toggleSubjectStatus(context, subject),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSubjectDialog(context, null),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Subject'),
      ),
    );
  }

  void _showSubjectDialog(BuildContext context, Subject? subject) {
    showDialog(
      context: context,
      builder: (context) => _SubjectFormDialog(
        subject: subject,
        departments: ref.read(subjectDepartmentsProvider).value ?? [],
        teachers: ref.read(subjectTeachersProvider).value ?? [],
      ),
    );
  }

  void _deleteSubject(BuildContext context, Subject subject) {
    showDialog(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete Subject',
        message: 'Are you sure you want to delete ${subject.name}?',
        onDelete: () async {
          try {
            await FirebaseService().deleteSubject(subject.id);
            if (context.mounted) AppSnackbar.show(context, 'Subject deleted');
          } catch (e) {
            if (context.mounted) AppSnackbar.show(context, 'Unable to delete subject. Please try again.', isError: true);
          }
        },
      ),
    );
  }

  Future<void> _toggleSubjectStatus(BuildContext context, Subject subject) async {
    try {
      await FirebaseService().updateSubject(subject.copyWith(active: !subject.active));
      if (context.mounted) {
        AppSnackbar.show(context, subject.active ? 'Subject disabled' : 'Subject enabled');
      }
    } catch (e) {
      if (context.mounted) AppSnackbar.show(context, 'Unable to update subject. Please try again.', isError: true);
    }
  }
}

class _FilterDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.radiusLg,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(label),
          items: items.map((item) {
            final display = item == 'all' ? 'All' : item;
            return DropdownMenuItem(value: item, child: Text(display, style: const TextStyle(fontSize: 13)));
          }).toList(),
          onChanged: (v) => onChanged(v ?? 'all'),
        ),
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  final Subject subject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;

  const _SubjectCard({
    required this.subject,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
  });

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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: AppRadius.radiusMd,
            ),
            child: const Icon(AppIcons.book, color: AppColors.success, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subject.name,
                        style: AppTypography.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
                      decoration: BoxDecoration(
                        color: subject.active
                            ? AppColors.success.withValues(alpha: 0.1)
                            : AppColors.danger.withValues(alpha: 0.1),
                        borderRadius: AppRadius.radiusXs,
                      ),
                      child: Text(
                        subject.active ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: subject.active ? AppColors.success : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Code: ${subject.code}',
                  style: AppTypography.bodySmall,
                ),
                if (subject.department != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${subject.department}${subject.year != null ? ' • Year ${subject.year}' : ''}',
                    style: AppTypography.mutedSmall,
                  ),
                ],
                if (subject.teacherName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Teacher: ${subject.teacherName}',
                    style: AppTypography.mutedSmall,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(AppIcons.edit, size: 18, color: AppColors.primary),
            onPressed: onEdit,
            tooltip: 'Edit',
          ),
          IconButton(
            icon: Icon(
              subject.active ? AppIcons.close : AppIcons.checkCircle,
              size: 18,
              color: subject.active ? AppColors.warning : AppColors.success,
            ),
            onPressed: onToggleStatus,
            tooltip: subject.active ? 'Disable' : 'Enable',
          ),
          IconButton(
            icon: const Icon(AppIcons.delete, size: 18, color: AppColors.danger),
            onPressed: onDelete,
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}

class _SubjectFormDialog extends StatefulWidget {
  final Subject? subject;
  final List<Department> departments;
  final List<model_user.User> teachers;

  const _SubjectFormDialog({
    this.subject,
    required this.departments,
    required this.teachers,
  });

  @override
  State<_SubjectFormDialog> createState() => _SubjectFormDialogState();
}

class _SubjectFormDialogState extends State<_SubjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _codeController;
  String? _department;
  String? _year;
  String? _teacherId;
  String? _teacherName;
  bool _active = true;
  bool _isLoading = false;

  final _years = ['1', '2', '3', '4'];

  @override
  void initState() {
    super.initState();
    final s = widget.subject;
    _nameController = TextEditingController(text: s?.name ?? '');
    _codeController = TextEditingController(text: s?.code ?? '');
    _department = s?.department;
    _year = s?.year;
    _teacherId = s?.teacherId;
    _teacherName = s?.teacherName;
    _active = s?.active ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      final subject = Subject(
        id: widget.subject?.id ?? '',
        name: _nameController.text.trim(),
        code: _codeController.text.trim().toUpperCase(),
        department: _department,
        year: _year,
        teacherId: _teacherId,
        teacherName: _teacherName,
        active: _active,
      );

      if (widget.subject == null) {
        await FirebaseService().createSubject(subject);
      } else {
        await FirebaseService().updateSubject(subject);
      }

      if (mounted) {
        AppSnackbar.show(context, widget.subject == null ? 'Subject created' : 'Subject updated');
        context.pop();
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Unable to save subject. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.subject == null ? 'Create Subject' : 'Edit Subject'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Subject Name'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _codeController,
                  decoration: const InputDecoration(labelText: 'Subject Code'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _department,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: widget.departments.map((d) => DropdownMenuItem(value: d.name, child: Text(d.name))).toList(),
                  onChanged: (v) => setState(() => _department = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _year,
                  decoration: const InputDecoration(labelText: 'Year'),
                  items: _years.map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList(),
                  onChanged: (v) => setState(() => _year = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _teacherId,
                  decoration: const InputDecoration(labelText: 'Assigned Teacher'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('None')),
                    ...widget.teachers.map((t) => DropdownMenuItem(
                      value: t.teacherId ?? t.uid,
                      child: Text(t.name),
                    )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _teacherId = v;
                      final teacher = widget.teachers.firstWhere(
                        (t) => (t.teacherId ?? t.uid) == v,
                        orElse: () => model_user.User(uid: '', name: '', email: '', role: 'teacher'),
                      );
                      _teacherName = teacher.name;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile(
                  title: const Text('Active'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => context.pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(widget.subject == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }
}