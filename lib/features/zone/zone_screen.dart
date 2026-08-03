import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/zone.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_icons.dart';

class ZoneScreen extends ConsumerStatefulWidget {
  const ZoneScreen({super.key});

  @override
  ConsumerState<ZoneScreen> createState() => _ZoneScreenState();
}

class _ZoneScreenState extends ConsumerState<ZoneScreen> {
  String _selectedDay = 'All';
  String _selectedSection = 'All';

  final List<String> _days = ['All', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  final List<String> _sections = ['All', 'A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Zone Configuration'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _FilterBar(
              selectedDay: _selectedDay,
              selectedSection: _selectedSection,
              days: _days,
              sections: _sections,
              onDayChanged: (day) => setState(() => _selectedDay = day),
              onSectionChanged: (section) => setState(() => _selectedSection = section),
            ),
            const SizedBox(height: 16),
            Expanded(child: _ZoneList(selectedDay: _selectedDay, selectedSection: _selectedSection)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Create Zone',
        onPressed: () => _showCreateZoneDialog(context),
        child: const Icon(AppIcons.add),
      ),
    );
  }

  void _showCreateZoneDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => _ZoneCreateDialog(),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String selectedDay;
  final String selectedSection;
  final List<String> days;
  final List<String> sections;
  final ValueChanged<String> onDayChanged;
  final ValueChanged<String> onSectionChanged;

  const _FilterBar({
    required this.selectedDay,
    required this.selectedSection,
    required this.days,
    required this.sections,
    required this.onDayChanged,
    required this.onSectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: selectedDay,
            decoration: const InputDecoration(
              labelText: 'Filter by Day',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: days.map((day) {
              return DropdownMenuItem(value: day, child: Text(day));
            }).toList(),
            onChanged: (value) => onDayChanged(value!),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: selectedSection,
            decoration: const InputDecoration(
              labelText: 'Filter by Section',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: sections.map((section) {
              return DropdownMenuItem(value: section, child: Text(section));
            }).toList(),
            onChanged: (value) => onSectionChanged(value!),
          ),
        ),
      ],
    );
  }
}

class _ZoneCreateDialog extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = GlobalKey<FormState>();
    final sectionController = TextEditingController();
    final teacherIdController = TextEditingController();
    final periodNoController = TextEditingController(text: '1');
    final dayController = TextEditingController();
    final startTimeController = TextEditingController();
    final endTimeController = TextEditingController();
    final studentWhitelistController = TextEditingController();
    final backupTeachersController = TextEditingController();

    return AlertDialog(
      title: const Text('Create New Zone'),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: sectionController,
                decoration: const InputDecoration(labelText: 'Section'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: teacherIdController,
                decoration: const InputDecoration(labelText: 'Teacher ID'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: periodNoController,
                decoration: const InputDecoration(labelText: 'Period Number'),
                keyboardType: TextInputType.number,
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: dayController,
                decoration: const InputDecoration(labelText: 'Day of Week (Monday, etc.)'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: startTimeController,
                decoration: const InputDecoration(labelText: 'Start Time (HH:MM)'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: endTimeController,
                decoration: const InputDecoration(labelText: 'End Time (HH:MM)'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: studentWhitelistController,
                decoration: const InputDecoration(
                  labelText: 'Student IDs (comma-separated)',
                  helperText: 'Optional: Leave empty for no whitelist',
                ),
                maxLines: 2,
              ),
              TextFormField(
                controller: backupTeachersController,
                decoration: const InputDecoration(
                  labelText: 'Backup Teachers (comma-separated)',
                  helperText: 'Optional: Leave empty for no backup chain',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              final studentWhitelist = studentWhitelistController.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final backupTeachers = backupTeachersController.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();

              final zone = Zone(
                zoneId: '',
                section: sectionController.text,
                assignedTeacherId: teacherIdController.text,
                periodNo: int.parse(periodNoController.text),
                dayOfWeek: dayController.text,
                startTime: startTimeController.text,
                endTime: endTimeController.text,
                studentWhitelist: studentWhitelist,
                backupTeacherOrder: backupTeachers,
              );

              FirebaseService().createZone(zone).then((_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Zone created successfully')),
                );
                context.pop();
              }).catchError((error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error creating zone: $error')),
                );
              });
            }
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ZoneList extends ConsumerWidget {
  final String selectedDay;
  final String selectedSection;

  const _ZoneList({
    required this.selectedDay,
    required this.selectedSection,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zonesStream = FirebaseService().getZones();

    return StreamBuilder<List<Zone>>(
      stream: zonesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final allZones = snapshot.data ?? [];

        // Apply filters
        final filteredZones = allZones.where((zone) {
          final dayMatch = selectedDay == 'All' || zone.dayOfWeek == selectedDay;
          final sectionMatch = selectedSection == 'All' || zone.section == selectedSection;
          return dayMatch && sectionMatch;
        }).toList();

        if (filteredZones.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(AppIcons.inbox, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'No zones found',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: filteredZones.length,
          itemBuilder: (context, index) {
            final zone = filteredZones[index];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: ListTile(
                title: Text('${zone.section} - Period ${zone.periodNo}'),
                subtitle: Text('${zone.dayOfWeek}, ${zone.startTime} - ${zone.endTime}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(AppIcons.copy, color: Colors.blue),
                      onPressed: () => _duplicateZone(context, zone),
                      tooltip: 'Duplicate Zone',
                    ),
                    IconButton(
                      icon: const Icon(AppIcons.edit),
                      onPressed: () => _editZone(context, zone),
                    ),
                    IconButton(
                      icon: const Icon(AppIcons.delete, color: Colors.red),
                      onPressed: () => _deleteZone(context, zone.zoneId),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _duplicateZone(BuildContext context, Zone zone) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Zone'),
        content: Text(
          'Create a copy of Section ${zone.section} - Period ${zone.periodNo}?',
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => context.pop(true),
            child: const Text('Duplicate'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // createZone assigns a new auto-generated zoneId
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
        );
        await FirebaseService().createZone(duplicate);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Zone duplicated successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error duplicating zone: $e')),
          );
        }
      }
    }
  }

  void _editZone(BuildContext context, Zone zone) {
    showDialog(
      context: context,
      builder: (context) => _ZoneEditDialog(zone: zone),
    );
  }

  Future<void> _deleteZone(BuildContext context, String zoneId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Zone'),
        content: const Text('Are you sure you want to delete this zone?'),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => context.pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseService().deleteZone(zoneId);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Zone deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting zone: $e')),
          );
        }
      }
    }
  }
}

class _ZoneEditDialog extends ConsumerStatefulWidget {
  final Zone zone;

  const _ZoneEditDialog({required this.zone});

  @override
  ConsumerState<_ZoneEditDialog> createState() => _ZoneEditDialogState();
}

class _ZoneEditDialogState extends ConsumerState<_ZoneEditDialog> {
  late TextEditingController _sectionController;
  late TextEditingController _teacherIdController;
  late TextEditingController _periodNoController;
  late TextEditingController _dayController;
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;
  late TextEditingController _studentWhitelistController;
  late TextEditingController _backupTeachersController;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _sectionController = TextEditingController(text: widget.zone.section);
    _teacherIdController = TextEditingController(text: widget.zone.assignedTeacherId);
    _periodNoController = TextEditingController(text: widget.zone.periodNo.toString());
    _dayController = TextEditingController(text: widget.zone.dayOfWeek);
    _startTimeController = TextEditingController(text: widget.zone.startTime);
    _endTimeController = TextEditingController(text: widget.zone.endTime);
    _studentWhitelistController = TextEditingController(
      text: widget.zone.studentWhitelist.join(', '),
    );
    _backupTeachersController = TextEditingController(
      text: widget.zone.backupTeacherOrder.join(', '),
    );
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Zone'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _sectionController,
                decoration: const InputDecoration(labelText: 'Section'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _teacherIdController,
                decoration: const InputDecoration(labelText: 'Teacher ID'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _periodNoController,
                decoration: const InputDecoration(labelText: 'Period Number'),
                keyboardType: TextInputType.number,
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _dayController,
                decoration: const InputDecoration(labelText: 'Day of Week'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _startTimeController,
                decoration: const InputDecoration(labelText: 'Start Time (HH:MM)'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _endTimeController,
                decoration: const InputDecoration(labelText: 'End Time (HH:MM)'),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              TextFormField(
                controller: _studentWhitelistController,
                decoration: const InputDecoration(
                  labelText: 'Student IDs (comma-separated)',
                  helperText: 'Optional: Leave empty for no whitelist',
                ),
                maxLines: 2,
              ),
              TextFormField(
                controller: _backupTeachersController,
                decoration: const InputDecoration(
                  labelText: 'Backup Teachers (comma-separated)',
                  helperText: 'Optional: Leave empty for no backup chain',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              final zone = Zone(
                zoneId: widget.zone.zoneId,
                section: _sectionController.text,
                assignedTeacherId: _teacherIdController.text,
                periodNo: int.parse(_periodNoController.text),
                dayOfWeek: _dayController.text,
                startTime: _startTimeController.text,
                endTime: _endTimeController.text,
                studentWhitelist: _parseIds(_studentWhitelistController.text),
                backupTeacherOrder: _parseIds(_backupTeachersController.text),
              );

              FirebaseService().updateZone(zone).then((_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Zone updated successfully')),
                );
                context.pop();
              }).catchError((error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error updating zone: $error')),
                );
              });
            }
          },
          child: const Text('Update'),
        ),
      ],
    );
  }

  List<String> _parseIds(String text) {
    return text.split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
