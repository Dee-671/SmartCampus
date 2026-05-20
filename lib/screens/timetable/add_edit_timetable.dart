import 'package:flutter/material.dart';

import '../../models/timetable_model.dart';

class AddEditTimetableScreen extends StatefulWidget {
  final TimetableEntry? entry;
  final String initialCourse;
  final String initialSemester;
  final String initialSection;

  const AddEditTimetableScreen({
    super.key,
    this.entry,
    required this.initialCourse,
    required this.initialSemester,
    required this.initialSection,
  });

  @override
  State<AddEditTimetableScreen> createState() => _AddEditTimetableScreenState();
}

class _AddEditTimetableScreenState extends State<AddEditTimetableScreen> {
  static const List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const List<String> _timeSlots = [
    '09:00-10:00',
    '10:00-11:00',
    '11:00-12:00',
    '12:00-13:00',
    '13:00-14:00',
    '14:00-15:00',
    '15:00-16:00',
  ];

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _courseController;
  late final TextEditingController _semesterController;
  late final TextEditingController _sectionController;
  late final TextEditingController _subjectController;
  late final TextEditingController _teacherController;
  late final TextEditingController _roomController;

  late String _selectedDay;
  late String _selectedTimeSlot;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _courseController = TextEditingController(text: entry?.course ?? widget.initialCourse);
    _semesterController = TextEditingController(text: entry?.semester ?? widget.initialSemester);
    _sectionController = TextEditingController(text: entry?.section ?? widget.initialSection);
    _subjectController = TextEditingController(text: entry?.subject ?? '');
    _teacherController = TextEditingController(text: entry?.teacher ?? '');
    _roomController = TextEditingController(text: entry?.room ?? '');
    _selectedDay = entry?.day ?? _days.first;
    _selectedTimeSlot = entry?.timeSlot ?? _timeSlots.first;
  }

  @override
  void dispose() {
    _courseController.dispose();
    _semesterController.dispose();
    _sectionController.dispose();
    _subjectController.dispose();
    _teacherController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final entry = TimetableEntry(
      id: widget.entry?.id ?? 0,
      course: _courseController.text.trim(),
      semester: _semesterController.text.trim(),
      section: _sectionController.text.trim(),
      day: _selectedDay,
      timeSlot: _selectedTimeSlot,
      subject: _subjectController.text.trim(),
      teacher: _teacherController.text.trim(),
      room: _roomController.text.trim(),
    );

    Navigator.pop(context, entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FD),
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Timetable' : 'Add Timetable'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'Update class details' : 'Create a new class slot',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Fill in the timetable information for the selected batch.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey.shade600,
                              ),
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            _buildTextField(_courseController, 'Course'),
                            _buildTextField(_semesterController, 'Semester'),
                            _buildTextField(_sectionController, 'Section'),
                            _buildDropdown(
                              label: 'Day',
                              value: _selectedDay,
                              options: _days,
                              onChanged: (value) => setState(() => _selectedDay = value!),
                            ),
                            _buildDropdown(
                              label: 'Time Slot',
                              value: _selectedTimeSlot,
                              options: _timeSlots,
                              onChanged: (value) => setState(() => _selectedTimeSlot = value!),
                            ),
                            _buildTextField(_subjectController, 'Subject'),
                            _buildTextField(_teacherController, 'Faculty'),
                            _buildTextField(_roomController, 'Room Number'),
                          ],
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submit,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              backgroundColor: const Color(0xFF4461F2),
                              foregroundColor: Colors.white,
                            ),
                            child: Text(_isEditing ? 'Save Changes' : 'Add Class'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return SizedBox(
      width: 330,
      child: TextFormField(
        controller: controller,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF8FAFF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      width: 330,
      child: DropdownButtonFormField<String>(
        value: value,
        items: options
            .map(
              (option) => DropdownMenuItem<String>(
                value: option,
                child: Text(option),
              ),
            )
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF8FAFF),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
