import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/academic_structure.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final academicYearsProvider = StreamProvider<List<AcademicYear>>((ref) {
  return FirebaseService().getAcademicYears();
});

final semestersProvider = StreamProvider<List<Semester>>((ref) {
  return FirebaseService().getSemesters();
});

final sectionsProvider = StreamProvider<List<Section>>((ref) {
  return FirebaseService().getSections();
});

class AcademicStructureScreen extends ConsumerStatefulWidget {
  const AcademicStructureScreen({super.key});

  @override
  ConsumerState<AcademicStructureScreen> createState() => _AcademicStructureScreenState();
}

class _AcademicStructureScreenState extends ConsumerState<AcademicStructureScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Academic Structure'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(AppIcons.calendar), text: 'Years'),
            Tab(icon: Icon(AppIcons.schedule), text: 'Semesters'),
            Tab(icon: Icon(AppIcons.people), text: 'Sections'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _YearsTab(),
          _SemestersTab(),
          _SectionsTab(),
        ],
      ),
    );
  }
}

class _YearsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yearsAsync = ref.watch(academicYearsProvider);
    return Scaffold(
      body: yearsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Error: $err', onRetry: () => ref.invalidate(academicYearsProvider)),
        data: (years) {
          if (years.isEmpty) {
            return const EmptyState(message: 'No academic years found', subtitle: 'Add years (1, 2, 3, 4)', icon: AppIcons.calendar);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: years.length,
            itemBuilder: (context, index) {
              final year = years[index];
              return _StructureCard(
                title: year.label,
                subtitle: 'Year ${year.value}${year.department != null ? ' - ${year.department}' : ''}',
                isActive: year.active,
                onEdit: () => _showYearDialog(context, year),
                onDelete: () => _deleteYear(context, ref, year),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showYearDialog(context, null), child: const Icon(AppIcons.add)),
    );
  }

  void _showYearDialog(BuildContext context, AcademicYear? year) {
    final nameCtrl = TextEditingController(text: year?.label ?? '');
    final valueCtrl = TextEditingController(text: year?.value.toString() ?? '1');
    final deptCtrl = TextEditingController(text: year?.department ?? '');
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(year == null ? 'Add Year' : 'Edit Year'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Label'), validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
              TextFormField(controller: valueCtrl, decoration: const InputDecoration(labelText: 'Value (1-4)'), keyboardType: TextInputType.number, validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
              TextFormField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department (optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                try {
                  if (year == null) {
                    await FirebaseService().createAcademicYear(AcademicYear(id: '', label: nameCtrl.text.trim(), value: int.parse(valueCtrl.text), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim()));
                  } else {
                    await FirebaseService().updateAcademicYear(year.copyWith(label: nameCtrl.text.trim(), value: int.parse(valueCtrl.text), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim()));
                  }
                  if (context.mounted) { AppSnackbar.show(context, year == null ? 'Year created' : 'Year updated'); context.pop(); }
                } catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
              }
            },
            child: Text(year == null ? 'Create' : 'Update'),
          ),
        ],
      ),
    );
  }

  void _deleteYear(BuildContext context, WidgetRef ref, AcademicYear year) {
    showDialog(context: context, builder: (context) => DeleteDialog(title: 'Delete Year', message: 'Delete ${year.label}?', onDelete: () async {
      try { await FirebaseService().deleteAcademicYear(year.id); if (context.mounted) AppSnackbar.show(context, 'Year deleted'); }
      catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
    }));
  }
}

class _SemestersTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semestersAsync = ref.watch(semestersProvider);
    return Scaffold(
      body: semestersAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Error: $err', onRetry: () => ref.invalidate(semestersProvider)),
        data: (semesters) {
          if (semesters.isEmpty) return const EmptyState(message: 'No semesters found', subtitle: 'Add semesters', icon: AppIcons.schedule);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: semesters.length,
            itemBuilder: (context, index) {
              final sem = semesters[index];
              return _StructureCard(title: sem.label, subtitle: 'Semester ${sem.value}${sem.department != null ? ' - ${sem.department}' : ''}', isActive: sem.active, onEdit: () => _showSemesterDialog(context, sem), onDelete: () => _deleteSemester(context, ref, sem));
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showSemesterDialog(context, null), child: const Icon(AppIcons.add)),
    );
  }

  void _showSemesterDialog(BuildContext context, Semester? sem) {
    final nameCtrl = TextEditingController(text: sem?.label ?? '');
    final valueCtrl = TextEditingController(text: sem?.value.toString() ?? '1');
    final deptCtrl = TextEditingController(text: sem?.department ?? '');
    final yearCtrl = TextEditingController(text: sem?.year ?? '');
    final formKey = GlobalKey<FormState>();
    showDialog(context: context, builder: (context) => AlertDialog(
      title: Text(sem == null ? 'Add Semester' : 'Edit Semester'),
      content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Label'), validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
        TextFormField(controller: valueCtrl, decoration: const InputDecoration(labelText: 'Value (1-8)'), keyboardType: TextInputType.number, validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
        TextFormField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department (optional)')),
        TextFormField(controller: yearCtrl, decoration: const InputDecoration(labelText: 'Year (optional)')),
      ])),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
        ElevatedButton(onPressed: () async {
          if (formKey.currentState?.validate() ?? false) {
            try {
              if (sem == null) { await FirebaseService().createSemester(Semester(id: '', label: nameCtrl.text.trim(), value: int.parse(valueCtrl.text), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim(), year: yearCtrl.text.trim().isEmpty ? null : yearCtrl.text.trim())); }
              else { await FirebaseService().updateSemester(sem.copyWith(label: nameCtrl.text.trim(), value: int.parse(valueCtrl.text), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim(), year: yearCtrl.text.trim().isEmpty ? null : yearCtrl.text.trim())); }
              if (context.mounted) { AppSnackbar.show(context, sem == null ? 'Semester created' : 'Semester updated'); context.pop(); }
            } catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
          }
        }, child: Text(sem == null ? 'Create' : 'Update')),
      ],
    ));
  }

  void _deleteSemester(BuildContext context, WidgetRef ref, Semester sem) {
    showDialog(context: context, builder: (context) => DeleteDialog(title: 'Delete Semester', message: 'Delete ${sem.label}?', onDelete: () async {
      try { await FirebaseService().deleteSemester(sem.id); if (context.mounted) AppSnackbar.show(context, 'Semester deleted'); }
      catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
    }));
  }
}

class _SectionsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider);
    return Scaffold(
      body: sectionsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (err, _) => ErrorState(message: 'Error: $err', onRetry: () => ref.invalidate(sectionsProvider)),
        data: (sections) {
          if (sections.isEmpty) return const EmptyState(message: 'No sections found', subtitle: 'Add sections (A, B, C, D)', icon: AppIcons.people);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final sec = sections[index];
              return _StructureCard(title: 'Section ${sec.label}', subtitle: sec.department != null ? '${sec.department}${sec.year != null ? ' - Year ${sec.year}' : ''}' : 'General', isActive: sec.active, onEdit: () => _showSectionDialog(context, sec), onDelete: () => _deleteSection(context, ref, sec));
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showSectionDialog(context, null), child: const Icon(AppIcons.add)),
    );
  }

  void _showSectionDialog(BuildContext context, Section? sec) {
    final nameCtrl = TextEditingController(text: sec?.label ?? '');
    final deptCtrl = TextEditingController(text: sec?.department ?? '');
    final yearCtrl = TextEditingController(text: sec?.year ?? '');
    final formKey = GlobalKey<FormState>();
    showDialog(context: context, builder: (context) => AlertDialog(
      title: Text(sec == null ? 'Add Section' : 'Edit Section'),
      content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Section Label (e.g., A)'), validator: (v) => v?.isEmpty ?? true ? 'Required' : null),
        TextFormField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department (optional)')),
        TextFormField(controller: yearCtrl, decoration: const InputDecoration(labelText: 'Year (optional)')),
      ])),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('Cancel')),
        ElevatedButton(onPressed: () async {
          if (formKey.currentState?.validate() ?? false) {
            try {
              if (sec == null) { await FirebaseService().createSection(Section(id: '', label: nameCtrl.text.trim().toUpperCase(), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim(), year: yearCtrl.text.trim().isEmpty ? null : yearCtrl.text.trim())); }
              else { await FirebaseService().updateSection(sec.copyWith(label: nameCtrl.text.trim().toUpperCase(), department: deptCtrl.text.trim().isEmpty ? null : deptCtrl.text.trim(), year: yearCtrl.text.trim().isEmpty ? null : yearCtrl.text.trim())); }
              if (context.mounted) { AppSnackbar.show(context, sec == null ? 'Section created' : 'Section updated'); context.pop(); }
            } catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
          }
        }, child: Text(sec == null ? 'Create' : 'Update')),
      ],
    ));
  }

  void _deleteSection(BuildContext context, WidgetRef ref, Section sec) {
    showDialog(context: context, builder: (context) => DeleteDialog(title: 'Delete Section', message: 'Delete Section ${sec.label}?', onDelete: () async {
      try { await FirebaseService().deleteSection(sec.id); if (context.mounted) AppSnackbar.show(context, 'Section deleted'); }
      catch (e) { if (context.mounted) AppSnackbar.show(context, 'Error: $e', isError: true); }
    }));
  }
}

class _StructureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _StructureCard({required this.title, required this.subtitle, required this.isActive, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border.withValues(alpha: 0.5))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.darkText)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.mutedText)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: isActive ? AppColors.success.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(isActive ? 'Active' : 'Inactive', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isActive ? AppColors.success : AppColors.danger)),
        ),
        IconButton(icon: const Icon(AppIcons.edit, size: 20, color: AppColors.primary), onPressed: onEdit),
        IconButton(icon: const Icon(AppIcons.delete, size: 20, color: AppColors.danger), onPressed: onDelete),
      ]),
    );
  }
}