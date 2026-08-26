import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/zone.dart';
import '../../core/models/department.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final zonesProvider = StreamProvider<List<Zone>>((ref) {
  return FirebaseService().getZones();
});

final departmentsProvider = StreamProvider<List<Department>>((ref) {
  return FirebaseService().getDepartmentsStream();
});

class ZoneScreen extends ConsumerStatefulWidget {
  const ZoneScreen({super.key});

  @override
  ConsumerState<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends ConsumerState<ZoneScreen> {
  String _selectedDepartment = 'all';
  String _selectedStatus = 'all';
  final List<String> _departments = ['all'];

  @override
  Widget build(BuildContext context) {
    final zonesAsync = ref.watch(zonesProvider);
    final departmentsAsync = ref.watch(departmentsProvider);

    _departments.clear();
    _departments.add('all');
    _departments.addAll(departmentsAsync.value?.map((d) => d.name).toList() ?? []);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Zone Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(zonesProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.card,
            child: Row(
              children: [
                Expanded(
                  child: _FilterDropdown(
                    label: 'Department',
                    value: _selectedDepartment,
                    items: _departments,
                    onChanged: (v) => setState(() => _selectedDepartment = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterDropdown(
                    label: 'Status',
                    value: _selectedStatus,
                    items: const ['all', 'active', 'disabled'],
                    onChanged: (v) => setState(() => _selectedStatus = v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: zonesAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading zones...'),
              error: (err, _) => ErrorState(
                message: 'Error loading zones: $err',
                onRetry: () => ref.invalidate(zonesProvider),
              ),
              data: (zones) {
                final filtered = zones.where((zone) {
                  final deptName = departmentsAsync.value?.firstWhere(
                    (d) => d.id == zone.department,
                    orElse: () => Department(id: 'unknown', name: 'Unknown', code: 'UNK'),
                  ).name ?? 'Unknown';

                  final deptMatch = _selectedDepartment == 'all' || deptName == _selectedDepartment;
                  final statusMatch = _selectedStatus == 'all' || (zone.enabled ? 'active' : 'disabled') == _selectedStatus;
                  return deptMatch && statusMatch;
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    message: 'No zones found',
                    subtitle: 'Create a zone to get started',
                    icon: AppIcons.location,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final zone = filtered[index];
                    final deptName = departmentsAsync.value?.firstWhere(
                      (d) => d.id == zone.department,
                      orElse: () => Department(id: 'unknown', name: 'Unknown', code: 'UNK'),
                    ).name ?? 'Unknown';

                    return _ZoneCard(
                      zone: zone,
                      departmentName: deptName,
                      onEdit: () => _showZoneDialog(context, zone),
                      onDelete: () => _deleteZone(context, zone),
                      onToggleStatus: () => _toggleZoneStatus(context, zone),
                      onDuplicate: () => _duplicateZone(context, zone),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showZoneDialog(context, null),
        icon: const Icon(AppIcons.add),
        label: const Text('Create Zone'),
      ),
    );
  }

  void _showZoneDialog(BuildContext context, Zone? zone) {
    showDialog(
      context: context,
      builder: (context) => _ZoneFormDialog(
        zone: zone,
        departments: ref.read(departmentsProvider).value ?? [],
      ),
    );
  }

  void _deleteZone(BuildContext context, Zone zone) {
    showDialog(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete Zone',
        message: 'Are you sure you want to delete ${zone.section} - Period ${zone.periodNo}?',
        onDelete: () async {
          try {
            await FirebaseService().deleteZone(zone.zoneId);
            if (context.mounted) AppSnackbar.show(context, 'Zone deleted');
          } catch (e) {
            if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
          }
        },
      ),
    );
  }

  Future<void> _toggleZoneStatus(BuildContext context, Zone zone) async {
    try {
      final newEnabled = !zone.enabled;
      await FirebaseService().updateZone(zone.copyWith(enabled: newEnabled));
      if (context.mounted) AppSnackbar.show(context, 'Zone ${newEnabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
    }
  }

  Future<void> _duplicateZone(BuildContext context, Zone zone) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Zone'),
        content: Text('Create a copy of Section ${zone.section} - Period ${zone.periodNo}?'),
        actions: [
          TextButton(onPressed: () => context.pop(false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => context.pop(true), child: const Text('Duplicate')),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final duplicate = Zone(
          zoneId: '',
          section: zone.section,
          assignedTeacherId: zone.assignedTeacherId,
          periodNo: zone.periodNo,
          dayOfWeek: zone.dayOfWeek,
          startTime: zone.startTime,
          endTime: zone.endTime,
          studentWhitelist: List.of(zone.studentWhitelist),
          backupTeacherOrder: List.of(zone.backupTeacherOrder),
          department: zone.department,
          year: zone.year,
          subject: zone.subject,
          teacherName: zone.teacherName,
          semester: zone.semester,
          enabled: zone.enabled,
        );
        await FirebaseService().createZone(duplicate);
        if (context.mounted) AppSnackbar.show(context, 'Zone duplicated');
      } catch (e) {
        if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
      }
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(label),
          items: items.map((item) {
            final display = item == 'all' ? 'All' : item;
            return DropdownMenuItem(value: item, child: Text(display, style: const TextStyle(fontSize: 12)));
          }).toList(),
          onChanged: (v) => onChanged(v ?? 'all'),
        ),
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  final Zone zone;
  final String departmentName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;
  final VoidCallback onDuplicate;

  const _ZoneCard({
    required this.zone,
    required this.departmentName,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatus,
    required this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = zone.enabled;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? AppColors.border.withValues(alpha: 0.5) : AppColors.danger.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              AppIcons.location,
              color: isActive ? AppColors.primary : AppColors.danger,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Section ${zone.section} - Period ${zone.periodNo}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkText),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.success.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isActive ? 'active' : 'disabled',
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
                  '$departmentName | ${zone.dayOfWeek} | ${zone.startTime} - ${zone.endTime}',
                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                if (zone.assignedTeacherId.isNotEmpty)
                  Text(
                    'Teacher: ${zone.assignedTeacherId}',
                    style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(AppIcons.copy, size: 18, color: AppColors.accent),
                onPressed: onDuplicate,
                tooltip: 'Duplicate',
              ),
              IconButton(
                icon: const Icon(AppIcons.edit, size: 18, color: AppColors.primary),
                onPressed: onEdit,
                tooltip: 'Edit',
              ),
              IconButton(
                icon: Icon(isActive ? AppIcons.close : AppIcons.checkCircle, size: 18, color: isActive ? AppColors.warning : AppColors.success),
                onPressed: onToggleStatus,
                tooltip: isActive ? 'Disable' : 'Enable',
              ),
              IconButton(
                icon: const Icon(AppIcons.delete, size: 18, color: AppColors.danger),
                onPressed: onDelete,
                tooltip: 'Delete',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ZoneFormDialog extends StatefulWidget {
  final Zone? zone;
  final List<Department> departments;

  const _ZoneFormDialog({
    this.zone,
    required this.departments,
  });

  @override
  State<_ZoneFormDialog> createState() => _ZoneFormDialogState();
}

class _ZoneFormDialogState extends State<_ZoneFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _sectionController;
  late TextEditingController _teacherIdController;
  late TextEditingController _periodNoController;
  late TextEditingController _dayController;
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;
  late TextEditingController _studentWhitelistController;
  late TextEditingController _backupTeachersController;
  String? _selectedDepartment;
  bool _isLoading = false;

  final _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

  @override
  void initState() {
    super.initState();
    final zone = widget.zone;
    _sectionController = TextEditingController(text: zone?.section ?? '');
    _teacherIdController = TextEditingController(text: zone?.assignedTeacherId ?? '');
    _periodNoController = TextEditingController(text: zone?.periodNo.toString() ?? '1');
    _dayController = TextEditingController(text: zone?.dayOfWeek ?? '');
    _startTimeController = TextEditingController(text: zone?.startTime ?? '09:00');
    _endTimeController = TextEditingController(text: zone?.endTime ?? '10:00');
    _studentWhitelistController = TextEditingController(text: zone?.studentWhitelist.join(', ') ?? '');
    _backupTeachersController = TextEditingController(text: zone?.backupTeacherOrder.join(', ') ?? '');
    _selectedDepartment = zone?.department;
  }

  @override
  void dispose() {
    _sectionController.dispose();
    _teacherIdController.dispose();
    _periodNoController.dispose();
    _dayController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _studentWhitelistController.dispose();
    _backupTeachersController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      final zone = Zone(
        zoneId: widget.zone?.zoneId ?? '',
        section: _sectionController.text.trim(),
        assignedTeacherId: _teacherIdController.text.trim(),
        periodNo: int.parse(_periodNoController.text),
        dayOfWeek: _dayController.text.trim(),
        startTime: _startTimeController.text.trim(),
        endTime: _endTimeController.text.trim(),
        studentWhitelist: _studentWhitelistController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        backupTeacherOrder: _backupTeachersController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        department: _selectedDepartment,
        year: widget.zone?.year,
        subject: widget.zone?.subject,
        teacherName: widget.zone?.teacherName,
        semester: widget.zone?.semester,
        enabled: widget.zone?.enabled ?? true,
      );

      if (widget.zone == null) {
        await FirebaseService().createZone(zone);
      } else {
        await FirebaseService().updateZone(zone);
      }

      if (mounted) {
        AppSnackbar.show(context, widget.zone == null ? 'Zone created' : 'Zone updated');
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
      title: Text(widget.zone == null ? 'Create Zone' : 'Edit Zone'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedDepartment,
                decoration: const InputDecoration(labelText: 'Department'),
                items: widget.departments.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                onChanged: (v) => setState(() => _selectedDepartment = v),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _sectionController,
                decoration: const InputDecoration(labelText: 'Section'),
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _teacherIdController,
                decoration: const InputDecoration(labelText: 'Teacher ID'),
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _periodNoController,
                decoration: const InputDecoration(labelText: 'Period Number'),
                keyboardType: TextInputType.number,
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _dayController.text.isEmpty ? null : _dayController.text,
                decoration: const InputDecoration(labelText: 'Day'),
                items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) => _dayController.text = v ?? '',
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startTimeController,
                      decoration: const InputDecoration(labelText: 'Start (HH:MM)'),
                      validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _endTimeController,
                      decoration: const InputDecoration(labelText: 'End (HH:MM)'),
                      validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _studentWhitelistController,
                decoration: const InputDecoration(
                  labelText: 'Student Whitelist',
                  helperText: 'Comma-separated IDs',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _backupTeachersController,
                decoration: const InputDecoration(
                  labelText: 'Backup Teachers',
                  helperText: 'Comma-separated IDs',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _isLoading ? null : () => context.pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(widget.zone == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }
}