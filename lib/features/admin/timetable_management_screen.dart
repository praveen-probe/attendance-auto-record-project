import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/timetable_entry.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/ai_timetable_service.dart';
import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_icons.dart';
import '../../shared/constants/app_radius.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_typography.dart';
import '../../shared/widgets/app_states.dart';
import '../../shared/widgets/app_dialogs.dart';

final timetableEntriesProvider = StreamProvider<List<TimetableEntry>>((ref) {
  return FirebaseService().getTimetableEntries();
});

class TimetableManagementScreen extends ConsumerStatefulWidget {
  const TimetableManagementScreen({super.key});

  @override
  ConsumerState<TimetableManagementScreen> createState() => _TimetableManagementScreenState();
}

class _TimetableManagementScreenState extends ConsumerState<TimetableManagementScreen> {
  bool _isUploading = false;
  Map<String, dynamic>? _extractedTimetable;
  String? _extractionError;

  // Form controllers for manual timetable entry
  final _dayController = TextEditingController();
  final _periodController = TextEditingController();
  final _startTimeController = TextEditingController();
  final _endTimeController = TextEditingController();
  final _subjectController = TextEditingController();
  final _teacherController = TextEditingController();
  final _departmentController = TextEditingController();
  final _yearController = TextEditingController();
  final _sectionController = TextEditingController();

  @override
  void dispose() {
    _dayController.dispose();
    _periodController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _subjectController.dispose();
    _teacherController.dispose();
    _departmentController.dispose();
    _yearController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _uploadTimetable() async {
    // Placeholder for image upload - would use image_picker
    // In production, this would open the gallery and run OCR
    setState(() => _isUploading = true);

    try {
      // Simulated OCR text extraction
      const ocrText = '''
Monday P1 09:00-10:00 Mathematics Mr. Smith
Monday P2 10:00-11:00 Science Ms. Jones
''';

      final result = AIOrchestrator().extractTimetable(ocrText);
      if (mounted) {
        setState(() {
          _extractedTimetable = result;
          _isUploading = false;
        });

        if (result != null) {
          AppSnackbar.show(context, 'Timetable extracted. Review before approving.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _extractionError = e.toString();
          _isUploading = false;
        });
        AppSnackbar.show(context, 'Unable to extract timetable. Please try again.', isError: true);
      }
    }
  }

  Future<void> _approveTimetable() async {
    if (_extractedTimetable == null) return;

    try {
      final entry = TimetableEntry(
        id: '',
        dayOfWeek: _extractedTimetable!['day'] ?? 'Monday',
        periodNo: int.tryParse((_extractedTimetable!['period'] ?? '1').replaceAll(RegExp(r'[^\d]'), '')) ?? 1,
        startTime: _extractTime(_extractedTimetable!['timeRange'], true),
        endTime: _extractTime(_extractedTimetable!['timeRange'], false),
        subject: _extractedTimetable!['subject'] ?? 'Unknown',
        teacherId: _extractedTimetable!['teacher']?.toString() ?? '',
        department: _departmentController.text.trim(),
        year: _yearController.text.trim(),
        section: _sectionController.text.trim(),
      );

      await FirebaseService().createTimetableEntry(entry);
      if (mounted) {
        AppSnackbar.show(context, 'Timetable entry approved and saved');
        setState(() => _extractedTimetable = null);
      }
      ref.invalidate(timetableEntriesProvider);
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Error approving timetable: $e', isError: true);
    }
  }

  String _extractTime(String? timeRange, bool isStart) {
    if (timeRange == null) return '09:00';
    final match = RegExp(r'(\d{1,2}:\d{2})').allMatches(timeRange).toList();
    if (match.isEmpty) return '09:00';
    return isStart ? match[0].group(1)! : (match.length > 1 ? match[1].group(1)! : '10:00');
  }

  void _rejectTimetable() {
    setState(() => _extractedTimetable = null);
    AppSnackbar.show(context, 'Extraction rejected');
  }

  Future<void> _deleteTimetableEntry(String id) async {
    try {
      await FirebaseService().deleteTimetableEntry(id);
      if (mounted) AppSnackbar.show(context, 'Timetable entry deleted');
      ref.invalidate(timetableEntriesProvider);
    } catch (e) {
      if (mounted) AppSnackbar.show(context, 'Error deleting entry: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(timetableEntriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Timetable Management'),
        actions: [
          IconButton(
            icon: const Icon(AppIcons.upload),
            tooltip: 'Upload timetable image',
            onPressed: _isUploading ? null : _uploadTimetable,
          ),
        ],
      ),
      body: Column(
        children: [
          // Upload/Extract section
          _UploadSection(
            isUploading: _isUploading,
            extractedTimetable: _extractedTimetable,
            extractionError: _extractionError,
            onApprove: _approveTimetable,
            onReject: _rejectTimetable,
            departmentController: _departmentController,
            yearController: _yearController,
            sectionController: _sectionController,
          ),
          const Divider(height: 1),

          // Timetable entries list
          Expanded(
            child: entriesAsync.when(
              loading: () => const LoadingIndicator(message: 'Loading timetable...'),
              error: (err, _) => ErrorState(
                message: 'Unable to load timetable. Please try again.',
                onRetry: () => ref.invalidate(timetableEntriesProvider),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return const EmptyState(
                    message: 'No timetable entries found',
                    subtitle: 'Upload an image or create entries to get started',
                    icon: AppIcons.calendar,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _TimetableEntryCard(
                      entry: entry,
                      onDelete: () => _deleteTimetableEntry(entry.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadSection extends StatelessWidget {
  final bool isUploading;
  final Map<String, dynamic>? extractedTimetable;
  final String? extractionError;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final TextEditingController departmentController;
  final TextEditingController yearController;
  final TextEditingController sectionController;

  const _UploadSection({
    required this.isUploading,
    required this.extractedTimetable,
    required this.extractionError,
    required this.onApprove,
    required this.onReject,
    required this.departmentController,
    required this.yearController,
    required this.sectionController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      color: AppColors.card,
      child: isUploading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Upload Timetable',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Upload a timetable image (PNG, JPG, JPEG) to extract entries using AI.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                const SizedBox(height: AppSpacing.md),

                if (extractedTimetable != null) ...[
                  const Text('AI Extraction Result:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: AppSpacing.sm),

                  _ExtractionRow(label: 'Day', value: extractedTimetable!['day']?.toString() ?? 'N/A'),
                  _ExtractionRow(label: 'Period', value: extractedTimetable!['period']?.toString() ?? 'N/A'),
                  _ExtractionRow(label: 'Time', value: extractedTimetable!['timeRange']?.toString() ?? 'N/A'),
                  _ExtractionRow(label: 'Subject', value: extractedTimetable!['subject']?.toString() ?? 'N/A'),

                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: departmentController,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: yearController,
                    decoration: const InputDecoration(
                      labelText: 'Year',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: sectionController,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onApprove,
                          icon: const Icon(AppIcons.checkCircle, size: 18),
                          label: const Text('Approve & Save'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onReject,
                          icon: const Icon(AppIcons.close, size: 18),
                          label: const Text('Reject'),
                        ),
                      ),
                    ],
                  ),
                ] else if (extractionError != null) ...[
                  Text(
                    'Extraction Error: $extractionError',
                    style: const TextStyle(color: AppColors.danger, fontSize: 12),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: null, // Placeholder routed via appbar
                          icon: const Icon(AppIcons.upload, size: 18),
                          label: const Text('Select Image'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _ExtractionRow extends StatelessWidget {
  final String label;
  final String value;

  const _ExtractionRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text('$label: ', style: AppTypography.bodySmall),
          Expanded(child: Text(value, style: AppTypography.bodySmall)),
        ],
      ),
    );
  }
}

class _TimetableEntryCard extends StatelessWidget {
  final TimetableEntry entry;
  final VoidCallback onDelete;

  const _TimetableEntryCard({required this.entry, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: AppRadius.radiusMd,
              ),
              child: const Icon(AppIcons.calendar, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.subject, style: AppTypography.titleSmall),
                  Text(
                    '${entry.dayOfWeek} • P${entry.periodNo} • ${entry.startTime} - ${entry.endTime}',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.mutedText),
                  ),
                  Text('${entry.department} ${entry.year} ${entry.section}',
                    style: AppTypography.captionOne.copyWith(color: AppColors.mutedText)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(AppIcons.delete, color: AppColors.danger, size: 20),
              onPressed: onDelete,
              tooltip: 'Delete',
            ),
          ],
        ),
      ),
    );
  }
}