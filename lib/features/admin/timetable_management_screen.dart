import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/timetable_entry.dart';
import '../../core/models/department.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final timetableProvider = StreamProvider<List<TimetableEntry>>((ref) {
  return FirebaseService().getTimetableEntries();
});

final timetableDepartmentsProvider = StreamProvider<List<Department>>((ref) {
  return FirebaseService().getDepartments();
});

class TimetableManagementScreen extends ConsumerStatefulWidget {
  const TimetableManagementScreen({super.key});

  @override
  ConsumerState<TimetableManagementScreen> createState() => _TimetableManagementScreenState();
}

class _TimetableManagementScreenState extends ConsumerState<TimetableManagementScreen> {
  String _selectedDepartment = 'all';
  String _selectedDay = 'all';
  String _selectedSection = 'all';

  final _days = ['all', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  final _sections = ['all', 'A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    final timetableAsync = ref.watch(timetableProvider);
    final departmentsAsync = ref.watch(timetableDepartmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Timetable Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => ref.invalidate(timetableProvider),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter bar
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.card,
            child: Row(
              children: [
                Expanded(
                  child: _FilterDropdown(
                    label: 'Department',
                    value: _selectedDepartment,
                    items: ['all', ...(departmentsAsync.value ?? []).map((d) => d.name)],
                    onChanged: (v) => setState(() => _selectedDepartment = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterDropdown(
                    label: 'Day',
                    value: _selectedDay,
                    items: _days,
                    onChanged: (v) => setState(() => _selectedDay = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterDropdown(
                    label: 'Section',
                    value: _selectedSection,
                    items: _sections,
                    onChanged: (v) => setState(() => _selectedSection = v),
                  ),
                ),
              ],
            ),
          ),
          // Timetable list
          Expanded(
            child: timetableAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading timetable...'),
              error: (err, _) => ErrorState(
                message: 'Error loading timetable: $err',
                onRetry: () => ref.invalidate(timetableProvider),
              ),
              data: (entries) {
                final filtered = entries.where((e) {
                  final deptMatch = _selectedDepartment == 'all' || e.department == _selectedDepartment;
                  final dayMatch = _selectedDay == 'all' || e.dayOfWeek == _selectedDay;
                  final sectionMatch = _selectedSection == 'all' || e.section == _selectedSection;
                  return deptMatch && dayMatch && sectionMatch;
                }).toList()
                  ..sort((a, b) {
                    if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
                    return a.periodNo.compareTo(b.periodNo);
                  });

                if (filtered.isEmpty) {
                  return const EmptyState(
                    message: 'No timetable entries found',
                    subtitle: 'Create timetable entries or adjust filters',
                    icon: AppIcons.calendar,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return _TimetableCard(
                      entry: entry,
                      onEdit: () => _showEntryDialog(context, entry),
                      onDelete: () => _deleteEntry(context, entry),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEntryDialog(context, null),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Entry'),
      ),
    );
  }

  void _showEntryDialog(BuildContext context, TimetableEntry? entry) {
    showDialog(
      context: context,
      builder: (context) => _TimetableFormDialog(
        entry: entry,
        departments: ref.read(timetableDepartmentsProvider).value ?? [],
      ),
    );
  }

  void _deleteEntry(BuildContext context, TimetableEntry entry) {
    showDialog(
      context: context,
      builder: (context) => DeleteDialog(
        title: 'Delete Timetable Entry',
        message: 'Delete ${entry.subject} (${entry.dayOfWeek} P${entry.periodNo})?',
        onDelete: () async {
          try {
            await FirebaseService().deleteTimetableEntry(entry.id);
            if (context.mounted) AppSnackbar.show(context, 'Entry deleted');
          } catch (e) {
            if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true);
          }
        },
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

class _TimetableCard extends StatelessWidget {
  final TimetableEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TimetableCard({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                'P${entry.periodNo}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.subject,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkText),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.dayOfWeek} | ${entry.startTime} - ${entry.endTime}',
                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.department} - ${entry.year}${entry.section.isNotEmpty ? ' Sec ${entry.section}' : ''}',
                  style: const TextStyle(fontSize: 11, color: AppColors.mutedText),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(AppIcons.edit, size: 18, color: AppColors.primary),
            onPressed: onEdit,
            tooltip: 'Edit',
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

class _TimetableFormDialog extends StatefulWidget {
  final TimetableEntry? entry;
  final List<Department> departments;

  const _TimetableFormDialog({
    this.entry,
    required this.departments,
  });

  @override
  State<_TimetableFormDialog> createState() => _TimetableFormDialogState();
}

class _TimetableFormDialogState extends State<_TimetableFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _subjectController;
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;
  late TextEditingController _teacherIdController;
  late TextEditingController _teacherNameController;
  String? _department;
  String? _year;
  String? _section;
  String? _day;
  String? _periodNo;
  bool _isLoading = false;

  final _years = ['1', '2', '3', '4'];
  final _sections = ['A', 'B', 'C', 'D'];
  final _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  final _periods = ['1', '2', '3', '4', '5', '6', '7', '8'];

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _subjectController = TextEditingController(text: e?.subject ?? '');
    _startTimeController = TextEditingController(text: e?.startTime ?? '09:00');
    _endTimeController = TextEditingController(text: e?.endTime ?? '10:00');
    _teacherIdController = TextEditingController(text: e?.teacherId ?? '');
    _teacherNameController = TextEditingController(text: e?.teacherName ?? '');
    _department = e?.department ?? (widget.departments.isNotEmpty ? widget.departments.first.name : null);
    _year = e?.year;
    _section = e?.section;
    _day = e?.dayOfWeek;
    _periodNo = e?.periodNo.toString();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _teacherIdController.dispose();
    _teacherNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    try {
      final entry = TimetableEntry(
        id: widget.entry?.id ?? '',
        department: _department ?? '',
        year: _year ?? '',
        section: _section ?? '',
        dayOfWeek: _day ?? '',
        periodNo: int.parse(_periodNo ?? '1'),
        startTime: _startTimeController.text.trim(),
        endTime: _endTimeController.text.trim(),
        subject: _subjectController.text.trim(),
        teacherId: _teacherIdController.text.trim(),
        teacherName: _teacherNameController.text.trim().isEmpty ? null : _teacherNameController.text.trim(),
      );

      if (widget.entry == null) {
        await FirebaseService().createTimetableEntry(entry);
      } else {
        await FirebaseService().updateTimetableEntry(entry);
      }

      if (mounted) {
        AppSnackbar.show(context, widget.entry == null ? 'Entry created' : 'Entry updated');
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
      title: Text(widget.entry == null ? 'Add Timetable Entry' : 'Edit Timetable Entry'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _department,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: widget.departments.map((d) => DropdownMenuItem(value: d.name, child: Text(d.name))).toList(),
                  onChanged: (v) => setState(() => _department = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _year,
                  decoration: const InputDecoration(labelText: 'Year'),
                  items: _years.map((y) => DropdownMenuItem(value: y, child: Text('Year $y'))).toList(),
                  onChanged: (v) => setState(() => _year = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _section,
                  decoration: const InputDecoration(labelText: 'Section'),
                  items: _sections.map((s) => DropdownMenuItem(value: s, child: Text('Section $s'))).toList(),
                  onChanged: (v) => setState(() => _section = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _day,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                  onChanged: (v) => setState(() => _day = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _periodNo,
                  decoration: const InputDecoration(labelText: 'Period'),
                  items: _periods.map((p) => DropdownMenuItem(value: p, child: Text('Period $p'))).toList(),
                  onChanged: (v) => setState(() => _periodNo = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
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
                TextFormField(
                  controller: _teacherIdController,
                  decoration: const InputDecoration(labelText: 'Teacher ID'),
                  validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
                ),
                TextFormField(
                  controller: _teacherNameController,
                  decoration: const InputDecoration(labelText: 'Teacher Name (optional)'),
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
              : Text(widget.entry == null ? 'Create' : 'Update'),
        ),
      ],
    );
  }
}