import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/department.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final departmentsProvider = StreamProvider<List<Department>>((ref) {
  return FirebaseService().getDepartmentsStream();
});

class DepartmentManagementScreen extends ConsumerWidget {
  const DepartmentManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departmentsAsync = ref.watch(departmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Department Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(departmentsProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: departmentsAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading departments...'),
        error: (err, _) => ErrorState(
          message: 'Error loading departments: $err',
          onRetry: () => ref.invalidate(departmentsProvider),
        ),
        data: (departments) {
          if (departments.isEmpty) {
            return EmptyState(
              message: 'No departments found',
              subtitle: 'Create departments to use across the app',
              icon: AppIcons.business,
              action: ElevatedButton.icon(
                onPressed: () => _showCreateDialog(context, ref),
                icon: const Icon(AppIcons.add),
                label: const Text('Add Department'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: departments.length,
            itemBuilder: (context, index) {
              final dept = departments[index];
              return _DepartmentCard(
                department: dept,
                onEdit: () => _showEditDialog(context, ref, dept),
                onDelete: () => _showDeleteConfirmation(context, ref, dept),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context, ref),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Department'),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => _DepartmentFormDialog(
        departments: ref.read(departmentsProvider).value ?? [],
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref, Department dept) {
    showDialog(
      context: context,
      builder: (context) => _DepartmentFormDialog(
        department: dept,
        departments: ref.read(departmentsProvider).value ?? [],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref, Department dept) {
    showDialog(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete Department',
        message: 'Are you sure you want to delete ${dept.name}? This will not affect existing users.',
        onDelete: () async {
          try {
            await FirebaseService().deleteDepartment(dept.id);
            if (context.mounted) AppSnackbar.show(context, 'Department deleted successfully');
          } catch (e) {
            if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
          }
        },
      ),
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  final Department department;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DepartmentCard({
    required this.department,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(AppIcons.business, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  department.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Code: ${department.code}',
                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                if (department.hod != null && department.hod!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'HOD: ${department.hod}',
                    style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: department.active
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              department.active ? 'Active' : 'Inactive',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: department.active ? AppColors.success : AppColors.danger,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(AppIcons.edit, size: 20, color: AppColors.primary),
            onPressed: onEdit,
            tooltip: 'Edit',
          ),
          IconButton(
            icon: const Icon(AppIcons.delete, size: 20, color: AppColors.danger),
            onPressed: onDelete,
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}

class _DepartmentFormDialog extends StatefulWidget {
  final Department? department;
  final List<Department> departments;

  const _DepartmentFormDialog({
    this.department,
    required this.departments,
  });

  @override
  State<_DepartmentFormDialog> createState() => _DepartmentFormDialogState();
}

class _DepartmentFormDialogState extends State<_DepartmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _codeController;
  late TextEditingController _hodController;
  late TextEditingController _descriptionController;
  bool _active = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.department?.name ?? '');
    _codeController = TextEditingController(text: widget.department?.code ?? '');
    _hodController = TextEditingController(text: widget.department?.hod ?? '');
    _descriptionController = TextEditingController(text: widget.department?.description ?? '');
    _active = widget.department?.active ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _hodController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    try {
      if (widget.department == null) {
        final dept = Department(
          id: '',
          name: _nameController.text.trim(),
          code: _codeController.text.trim().toUpperCase(),
          hod: _hodController.text.trim().isEmpty ? null : _hodController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
        await FirebaseService().createDepartment(dept);
      } else {
        final dept = widget.department!.copyWith(
          name: _nameController.text.trim(),
          code: _codeController.text.trim().toUpperCase(),
          hod: _hodController.text.trim().isEmpty ? null : _hodController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          active: _active,
        );
        await FirebaseService().updateDepartment(dept);
      }

      if (mounted) {
        AppSnackbar.show(context, widget.department == null ? 'Department created' : 'Department updated');
        context.pop();
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.department == null ? 'Create Department' : 'Edit Department'),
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
                  decoration: const InputDecoration(labelText: 'Department Name'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                TextFormField(
                  controller: _codeController,
                  decoration: const InputDecoration(labelText: 'Department Code (e.g., CSE)'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                TextFormField(
                  controller: _hodController,
                  decoration: const InputDecoration(labelText: 'HOD Name (optional)'),
                ),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                  maxLines: 2,
                ),
                SwitchListTile(
                  title: const Text('Active'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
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
              : Text(widget.department == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }
}