import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/od_request.dart';
import '../../core/services/firebase_service.dart';
import '../../shared/constants/app_icons.dart';

class ODRequestScreen extends ConsumerStatefulWidget {
  const ODRequestScreen({super.key});

  @override
  ConsumerState<ODRequestScreen> createState() => _ODRequestScreenState();
}

class _ODRequestScreenState extends ConsumerState<ODRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  String _selectedType = 'period';
  String? _selectedSessionId;

  @override
  void dispose() {
    _reasonController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final request = ODRequest(
        requestId: DateTime.now().millisecondsSinceEpoch.toString(),
        studentId: 'current_student_id', // Would come from auth
        type: _selectedType,
        sessionId: _selectedSessionId,
        reason: _reasonController.text,
        description: _descriptionController.text,
        status: 'pending',
        timestamp: DateTime.now(),
      );

      await FirebaseService().createODRequest(request);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OD request submitted successfully')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting request: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request On Duty')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OD Request Type',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'period',
                    label: Text('Period'),
                    icon: Icon(AppIcons.schedule),
                  ),
                  ButtonSegment(
                    value: 'full_day',
                    label: Text('Full Day'),
                    icon: Icon(AppIcons.calendarToday),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() => _selectedType = newSelection.first);
                },
              ),
              const SizedBox(height: 24),
              if (_selectedType == 'period') ...[
                const Text(
                  'Select Period',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Choose a period',
                  ),
                  items: const [
                    DropdownMenuItem(value: '1', child: Text('Period 1')),
                    DropdownMenuItem(value: '2', child: Text('Period 2')),
                    DropdownMenuItem(value: '3', child: Text('Period 3')),
                    DropdownMenuItem(value: '4', child: Text('Period 4')),
                    DropdownMenuItem(value: '5', child: Text('Period 5')),
                    DropdownMenuItem(value: '6', child: Text('Period 6')),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedSessionId = value);
                  },
                  validator: (value) => value == null ? 'Please select a period' : null,
                ),
                const SizedBox(height: 24),
              ],
              const Text(
                'Reason',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _reasonController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Medical emergency, College event',
                ),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              const Text(
                'Description',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Provide additional details about your request',
                ),
                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitRequest,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Submit Request'),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Note: Your request will be sent to the assigned teacher for approval.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
