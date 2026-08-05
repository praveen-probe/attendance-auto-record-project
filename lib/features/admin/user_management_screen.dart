import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/user.dart' as model_user;
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

/// Provider that streams all users with optional filters
final usersProvider = StreamProvider<List<model_user.User>>((ref) {
  return FirebaseService().getAllUsersStream();
});

/// Provider that streams all departments for dropdowns
final departmentsListProvider = StreamProvider<List<String>>((ref) {
  return FirebaseService().getDepartments().map((deps) => deps.map((d) => d.name).toList());
});

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  String _searchQuery = '';
  String _roleFilter = 'all';
  String _departmentFilter = 'all';
  String _statusFilter = 'all';
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<model_user.User> _applyFilters(List<model_user.User> users) {
    var filtered = users;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((u) {
        return (u.name.toLowerCase().contains(query) ||
            u.email.toLowerCase().contains(query) ||
            (u.rollNo?.toLowerCase().contains(query) ?? false) ||
            (u.rollNumber?.toLowerCase().contains(query) ?? false) ||
            (u.employeeId?.toLowerCase().contains(query) ?? false) ||
            (u.teacherId?.toLowerCase().contains(query) ?? false));
      }).toList();
    }

    if (_roleFilter != 'all') {
      filtered = filtered.where((u) => u.role == _roleFilter).toList();
    }

    if (_departmentFilter != 'all') {
      filtered = filtered.where((u) => u.department == _departmentFilter).toList();
    }

    if (_statusFilter != 'all') {
      filtered = filtered.where((u) => u.status == _statusFilter).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);
    final departmentsAsync = ref.watch(departmentsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(usersProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          _FilterBar(
            searchQuery: _searchQuery,
            roleFilter: _roleFilter,
            departmentFilter: _departmentFilter,
            statusFilter: _statusFilter,
            departments: departmentsAsync.value ?? [],
            onSearchChanged: (val) => setState(() => _searchQuery = val),
            onRoleChanged: (val) => setState(() => _roleFilter = val),
            onDepartmentChanged: (val) => setState(() => _departmentFilter = val),
            onStatusChanged: (val) => setState(() => _statusFilter = val),
          ),
          const SizedBox(height: 8),
          // User List
          Expanded(
            child: usersAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading users...'),
              error: (err, _) => ErrorState(
                message: 'Error loading users: $err',
                onRetry: () => ref.invalidate(usersProvider),
              ),
              data: (users) {
                final filtered = _applyFilters(users);

                if (filtered.isEmpty) {
                  return EmptyState(
                    message: 'No users found',
                    subtitle: _searchQuery.isNotEmpty || _roleFilter != 'all' || _departmentFilter != 'all'
                        ? 'Try adjusting your filters'
                        : 'Create a new user to get started',
                    icon: AppIcons.people,
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final user = filtered[index];
                    return _UserCard(
                      user: user,
                      onEdit: () => _showEditDialog(context, user),
                      onDelete: () => _showDeleteConfirmation(context, user),
                      onToggleStatus: () => _toggleUserStatus(context, user),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context),
        icon: const Icon(AppIcons.personAdd),
        label: const Text('Add User'),
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => _UserFormDialog(
        departments: ref.read(departmentsListProvider).value ?? [],
      ),
    );
  }

  void _showEditDialog(BuildContext context, model_user.User user) {
    showDialog(
      context: context,
      builder: (context) => _UserFormDialog(
        user: user,
        departments: ref.read(departmentsListProvider).value ?? [],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, model_user.User user) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => DeleteDialog(
        title: 'Delete User',
        message: 'Are you sure you want to delete ${user.name}? This action cannot be undone.',
        onDelete: () async {
          try {
            await FirebaseService().deleteUser(user.uid);
            if (mounted) {
              AppSnackbar.showWithMessenger(messenger, 'User deleted successfully');
            }
          } catch (e) {
            if (mounted) {
              AppSnackbar.showWithMessenger(messenger, 'Error deleting user: $e', isError: true);
            }
          }
        },
      ),
    );
  }

  void _toggleUserStatus(BuildContext context, model_user.User user) async {
    final messenger = ScaffoldMessenger.of(context);
    final newStatus = user.status == 'active' ? 'disabled' : 'active';
    try {
      await FirebaseService().setUserStatus(user.uid, newStatus);
      if (mounted) {
        AppSnackbar.showWithMessenger(messenger, 'User ${newStatus == 'active' ? 'enabled' : 'disabled'} successfully');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showWithMessenger(messenger, 'Error updating user status: $e', isError: true);
      }
    }
  }
}

// ─── Filter Bar ────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final String searchQuery;
  final String roleFilter;
  final String departmentFilter;
  final String statusFilter;
  final List<String> departments;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onRoleChanged;
  final ValueChanged<String> onDepartmentChanged;
  final ValueChanged<String> onStatusChanged;

  const _FilterBar({
    required this.searchQuery,
    required this.roleFilter,
    required this.departmentFilter,
    required this.statusFilter,
    required this.departments,
    required this.onSearchChanged,
    required this.onRoleChanged,
    required this.onDepartmentChanged,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.card,
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search bar
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by name, email, roll no, employee ID...',
              prefixIcon: const Icon(AppIcons.search, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onChanged: onSearchChanged,
          ),
          const SizedBox(height: 12),
          // Filter dropdowns
          Row(
            children: [
              Expanded(
                child: _FilterDropdown(
                  label: 'Role',
                  value: roleFilter,
                  items: const ['all', 'student', 'teacher', 'admin'],
                  onChanged: onRoleChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterDropdown(
                  label: 'Department',
                  value: departmentFilter,
                  items: ['all', ...departments],
                  onChanged: onDepartmentChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FilterDropdown(
                  label: 'Status',
                  value: statusFilter,
                  items: const ['all', 'active', 'disabled'],
                  onChanged: onStatusChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(label),
          items: items.map((item) {
            final display = item == 'all' ? 'All' : item[0].toUpperCase() + item.substring(1);
            return DropdownMenuItem(value: item, child: Text(display, style: const TextStyle(fontSize: 13)));
          }).toList(),
          onChanged: (val) => onChanged(val ?? 'all'),
        ),
      ),
    );
  }
}

// ─── User Card ─────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  final model_user.User user;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;

  const _UserCard({
    required this.user,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
  });

  Color _roleColor(String role) {
    switch (role) {
      case 'student':
        return AppColors.studentColor;
      case 'teacher':
        return AppColors.teacherColor;
      case 'admin':
        return AppColors.adminColor;
      default:
        return AppColors.mutedText;
    }
  }

  IconData _roleIcon(String role) {
    switch (role) {
      case 'student':
        return AppIcons.student;
      case 'teacher':
        return AppIcons.teacher;
      case 'admin':
        return AppIcons.admin;
      default:
        return AppIcons.person;
    }
  }

  String _userIdLabel(model_user.User user) {
    switch (user.role) {
      case 'student':
        return 'Roll No: ${user.rollNo ?? user.rollNumber ?? 'N/A'}';
      case 'teacher':
        return 'Teacher ID: ${user.teacherId ?? user.employeeId ?? 'N/A'}';
      case 'admin':
        return 'Admin ID: ${user.adminId ?? user.employeeId ?? 'N/A'}';
      default:
        return 'ID: N/A';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = user.status == 'active';
    final roleColor = _roleColor(user.role);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_roleIcon(user.role), color: roleColor, size: 22),
            ),
            const SizedBox(width: 12),
            // User info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          user.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkText,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.success.withValues(alpha: 0.1)
                              : AppColors.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isActive ? 'Active' : 'Disabled',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isActive ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        _userIdLabel(user),
                        style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                      ),
                      const SizedBox(width: 8),
                      if (user.department != null) ...[
                        Text(
                          '• ${user.department}',
                          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                        ),
                      ],
                      if (user.section != null) ...[
                        Text(
                          '• Sec ${user.section}',
                          style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Actions
            PopupMenuButton<String>(
              icon: const Icon(AppIcons.more, color: AppColors.mutedText, size: 20),
              onSelected: (action) {
                switch (action) {
                  case 'edit':
                    onEdit();
                  case 'delete':
                    onDelete();
                  case 'toggle':
                    onToggleStatus();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Row(
                  children: [
                    Icon(AppIcons.edit, size: 18, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ],
                )),
                PopupMenuItem(
                  value: 'toggle',
                  child: Row(
                    children: [
                      Icon(
                        isActive ? AppIcons.personOff : AppIcons.checkCircle,
                        size: 18,
                        color: isActive ? AppColors.warning : AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Text(isActive ? 'Disable' : 'Enable'),
                    ],
                  ),
                ),
                const PopupMenuItem(value: 'delete', child: Row(
                  children: [
                    Icon(AppIcons.delete, size: 18, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── User Form Dialog (Create/Edit) ────────────────────────────────────────

class _UserFormDialog extends ConsumerStatefulWidget {
  final model_user.User? user;
  final List<String> departments;

  const _UserFormDialog({
    this.user,
    required this.departments,
  });

  @override
  ConsumerState<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends ConsumerState<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _rollNoController;
  late TextEditingController _employeeIdController;
  late TextEditingController _teacherIdController;
  late TextEditingController _adminIdController;
  late TextEditingController _passwordController;
  String _selectedRole = 'student';
  String? _selectedDepartment;
  String? _selectedYear;
  String? _selectedSection;
  bool _isLoading = false;

  final _years = ['1', '2', '3', '4'];
  final _sections = ['A', 'B', 'C', 'D'];
  final _roles = ['student', 'teacher', 'admin'];

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _rollNoController = TextEditingController(text: user?.rollNo ?? user?.rollNumber ?? '');
    _employeeIdController = TextEditingController(text: user?.employeeId ?? '');
    _teacherIdController = TextEditingController(text: user?.teacherId ?? '');
    _adminIdController = TextEditingController(text: user?.adminId ?? '');
    _passwordController = TextEditingController();
    _selectedRole = user?.role ?? 'student';
    _selectedDepartment = user?.department ?? (widget.departments.isNotEmpty ? widget.departments.first : null);
    _selectedYear = user?.year;
    _selectedSection = user?.section;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _rollNoController.dispose();
    _employeeIdController.dispose();
    _teacherIdController.dispose();
    _adminIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    try {
      if (widget.user == null) {
        // Create new user via Firebase Auth
        // Note: This requires the admin to be signed in and have admin privileges
        // In production, this would go through a Cloud Function
        final email = _emailController.text.trim();
        final password = _passwordController.text.trim();
        if (password.isEmpty) {
          throw Exception('Password is required for new users');
        }

        // Note: In production, user creation would go through a Cloud Function
        // using the Admin SDK. For now, we create the Firestore document directly.
        final uid = DateTime.now().millisecondsSinceEpoch.toString();
        final newUser = model_user.User(
          uid: uid,
          name: _nameController.text.trim(),
          email: email,
          role: _selectedRole,
          phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
          rollNo: _selectedRole == 'student' ? _rollNoController.text.trim() : null,
          employeeId: _selectedRole == 'teacher' ? _employeeIdController.text.trim() : null,
          teacherId: _selectedRole == 'teacher' ? _teacherIdController.text.trim() : null,
          adminId: _selectedRole == 'admin' ? _adminIdController.text.trim() : null,
          department: _selectedDepartment,
          year: _selectedRole == 'student' ? _selectedYear : null,
          section: _selectedRole == 'student' ? _selectedSection : null,
          status: 'active',
          createdAt: DateTime.now(),
        );
        await FirebaseService().createUser(uid, newUser);
      } else {
        // Update existing user
        final updatedUser = widget.user!.copyWith(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
          rollNo: _selectedRole == 'student' ? _rollNoController.text.trim() : null,
          employeeId: _selectedRole == 'teacher' ? _employeeIdController.text.trim() : null,
          teacherId: _selectedRole == 'teacher' ? _teacherIdController.text.trim() : null,
          adminId: _selectedRole == 'admin' ? _adminIdController.text.trim() : null,
          department: _selectedDepartment,
          year: _selectedRole == 'student' ? _selectedYear : null,
          section: _selectedRole == 'student' ? _selectedSection : null,
        );
        await FirebaseService().updateUser(updatedUser);
      }

      if (mounted) {
        AppSnackbar.show(context, widget.user == null ? 'User created successfully' : 'User updated successfully');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, 'Error: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.user != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit User' : 'Create New User'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Role selector
                Row(
                  children: _roles.map((role) {
                    final isSelected = _selectedRole == role;
                    final color = role == 'student' ? AppColors.studentColor
                        : role == 'teacher' ? AppColors.teacherColor
                        : AppColors.adminColor;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(role[0].toUpperCase() + role.substring(1)),
                          selected: isSelected,
                          selectedColor: color.withValues(alpha: 0.15),
                          onSelected: (_) => setState(() => _selectedRole = role),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Phone (optional)'),
                  keyboardType: TextInputType.phone,
                ),
                if (!isEditing) ...[
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Temporary Password'),
                    obscureText: true,
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                ],
                const SizedBox(height: 8),
                // Department dropdown
                DropdownButtonFormField<String>(
                  initialValue: _selectedDepartment,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: widget.departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                  onChanged: (val) => setState(() => _selectedDepartment = val),
                ),
                // Role-specific fields
                if (_selectedRole == 'student') ...[
                  TextFormField(
                    controller: _rollNoController,
                    decoration: const InputDecoration(labelText: 'Roll Number'),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedYear,
                    decoration: const InputDecoration(labelText: 'Year'),
                    items: _years.map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList(),
                    onChanged: (val) => setState(() => _selectedYear = val),
                    validator: (v) => v == null ? 'Required' : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSection,
                    decoration: const InputDecoration(labelText: 'Section'),
                    items: _sections.map((s) => DropdownMenuItem(value: s, child: Text('Section $s'))).toList(),
                    onChanged: (val) => setState(() => _selectedSection = val),
                    validator: (v) => v == null ? 'Required' : null,
                  ),
                ],
                if (_selectedRole == 'teacher') ...[
                  TextFormField(
                    controller: _employeeIdController,
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: _teacherIdController,
                    decoration: const InputDecoration(labelText: 'Teacher ID'),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                ],
                if (_selectedRole == 'admin') ...[
                  TextFormField(
                    controller: _adminIdController,
                    decoration: const InputDecoration(labelText: 'Admin ID'),
                    validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                  ),
                ],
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
              : Text(isEditing ? 'Update' : 'Create'),
        ),
      ],
    );
  }
}