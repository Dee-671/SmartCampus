import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/announcement_service.dart';

class CreateAnnouncementScreen extends StatefulWidget {
  const CreateAnnouncementScreen({super.key});

  @override
  State<CreateAnnouncementScreen> createState() => _CreateAnnouncementScreenState();
}

class _CreateAnnouncementScreenState extends State<CreateAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = AnnouncementService();
  
  String _title = '';
  String _content = '';
  String _type = 'General';
  String _priority = 'Normal';
  
  String _targetType = 'Global';
  String _targetValue = 'All';
  int? _selectedSemester;
  
  DateTime? _scheduledAt;
  DateTime? _expiresAt;
  
  bool _isLoading = false;

  final List<String> _types = ['General', 'Academic', 'Urgent', 'Pinned'];
  final List<String> _priorities = ['Normal', 'Urgent', 'Critical'];
  final List<String> _targetTypes = ['Global', 'Department', 'Class', 'Subject', 'Teacher', 'Admin'];

  List<dynamic> _classes = [];
  List<dynamic> _departments = [];
  List<dynamic> _subjects = [];
  List<dynamic> _slots = [];

  @override
  void initState() {
    super.initState();
    _checkRole();
    _loadDependencies();
  }

  Future<void> _checkRole() async {
    final prefs = await SharedPreferences.getInstance();
    final String role = (prefs.getString("userRole") ?? 'student').toLowerCase().trim();
    
    if (role == 'student' && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Access Denied: Only staff can post announcements")),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _loadDependencies() async {
    setState(() => _isLoading = true);
    final contextData = await _service.fetchAudienceContext();
    
    if (mounted) {
      setState(() {
        _classes = contextData['classes'] ?? [];
        _departments = contextData['departments'] ?? [];
        _subjects = contextData['subjects'] ?? [];
        _slots = contextData['slots'] ?? [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      appBar: AppBar(
        title: Text("Create Announcement", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel("Title"),
                  TextFormField(
                    decoration: _inputDecoration("e.g., Campus Holiday Notice"),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                    onSaved: (v) => _title = v!,
                  ),
                  const SizedBox(height: 24),
                  
                  _buildLabel("Category"),
                  DropdownButtonFormField<String>(
                    value: _type,
                    isExpanded: true,
                    items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() => _type = v!),
                    decoration: _inputDecoration(""),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel("Priority"),
                  DropdownButtonFormField<String>(
                    value: _priority,
                    isExpanded: true,
                    items: _priorities.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                    onChanged: (v) => setState(() => _priority = v!),
                    decoration: _inputDecoration(""),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel("Target Audience"),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonHideUnderline(
                            child: DropdownButtonFormField<String>(
                              value: _targetType,
                              isExpanded: true,
                              items: _targetTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, style: GoogleFonts.inter(fontSize: 14)))).toList(),
                              onChanged: (v) => setState(() {
                                _targetType = v!;
                                _targetValue = (v == 'Global' || v == 'Teacher' || v == 'Admin') ? 'All' : '';
                              }),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ),
                        Container(height: 24, width: 1, color: isDark ? Colors.white10 : Colors.grey.shade300, margin: const EdgeInsets.symmetric(horizontal: 12)),
                        Expanded(
                          flex: 4,
                          child: (_targetType == 'Global' || _targetType == 'Teacher' || _targetType == 'Admin')
                            ? Text(
                                _targetType == 'Global' 
                                  ? "All Campus" 
                                  : (_targetType == 'Teacher' ? "All Teachers" : "All Administrators"),
                                style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 14)
                              )
                            : (_targetType == 'Class')
                                ? DropdownButtonHideUnderline(
                                    child: DropdownButtonFormField<String>(
                                      value: (_classes.contains(_targetValue) && _targetValue.isNotEmpty) ? _targetValue : null,
                                      isExpanded: true,
                                      hint: Text("Select Class", style: GoogleFonts.inter(fontSize: 14)),
                                      items: _classes.isEmpty 
                                        ? [const DropdownMenuItem(value: null, child: Text("No classes found"))]
                                        : _classes.map((c) => DropdownMenuItem(
                                            value: c.toString(),
                                            child: Text(c.toString(), style: GoogleFonts.inter(fontSize: 14)),
                                          )).toList(),
                                      onChanged: (v) => v != null ? setState(() => _targetValue = v) : null,
                                      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                                      validator: (v) => (_targetType == 'Class' && (v == null || v.isEmpty)) ? "Required" : null,
                                    ),
                                  )
                                : (_targetType == 'Department')
                                  ? DropdownButtonHideUnderline(
                                      child: DropdownButtonFormField<String>(
                                        value: (_departments.contains(_targetValue) && _targetValue.isNotEmpty) ? _targetValue : null,
                                        isExpanded: true,
                                        hint: Text("Select Dept", style: GoogleFonts.inter(fontSize: 14)),
                                        items: _departments.isEmpty 
                                          ? [const DropdownMenuItem(value: null, child: Text("No depts found"))]
                                          : _departments.map((d) => DropdownMenuItem(
                                              value: d.toString(),
                                              child: Text(d.toString(), style: GoogleFonts.inter(fontSize: 14)),
                                            )).toList(),
                                        onChanged: (v) => v != null ? setState(() => _targetValue = v) : null,
                                        decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                                        validator: (v) => (_targetType == 'Department' && (v == null || v.isEmpty)) ? "Required" : null,
                                      ),
                                    )
                                  : (_targetType == 'Subject')
                                    ? DropdownButtonHideUnderline(
                                        child: DropdownButtonFormField<String>(
                                          value: (_subjects.any((s) => s['id'].toString() == _targetValue) && _targetValue.isNotEmpty) ? _targetValue : null,
                                          isExpanded: true,
                                          hint: Text("Select Subject", style: GoogleFonts.inter(fontSize: 14)),
                                          items: _subjects.isEmpty 
                                            ? [const DropdownMenuItem(value: null, child: Text("No subjects found"))]
                                            : _subjects.map((s) => DropdownMenuItem(
                                                value: s['id'].toString(),
                                                child: Text(s['name'].toString(), style: GoogleFonts.inter(fontSize: 14)),
                                              )).toList(),
                                          onChanged: (v) => v != null ? setState(() => _targetValue = v) : null,
                                          decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                                          validator: (v) => (_targetType == 'Subject' && (v == null || v.isEmpty)) ? "Required" : null,
                                        ),
                                      )
                                    : (_targetType == 'TimetableSlot')
                                      ? DropdownButtonHideUnderline(
                                          child: DropdownButtonFormField<String>(
                                            value: (_slots.any((s) => s['id'].toString() == _targetValue) && _targetValue.isNotEmpty) ? _targetValue : null,
                                            isExpanded: true,
                                            hint: Text("Select Slot", style: GoogleFonts.inter(fontSize: 14)),
                                            items: _slots.isEmpty 
                                              ? [const DropdownMenuItem(value: null, child: Text("No slots found"))]
                                              : _slots.map((s) => DropdownMenuItem(
                                                  value: s['id'].toString(),
                                                  child: Text("${s['day']}: ${s['subject_name']} (${s['class_id']})", style: GoogleFonts.inter(fontSize: 13), overflow: TextOverflow.ellipsis),
                                                )).toList(),
                                            onChanged: (v) => v != null ? setState(() => _targetValue = v) : null,
                                            decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                                            validator: (v) => (_targetType == 'TimetableSlot' && (v == null || v.isEmpty)) ? "Required" : null,
                                          ),
                                        )
                                      : TextFormField(
                                        initialValue: _targetValue,
                                        style: GoogleFonts.inter(fontSize: 14),
                                        decoration: InputDecoration(
                                          hintText: "Enter value",
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        onChanged: (v) => _targetValue = v,
                                        validator: (v) => (_targetType != 'Global' && v!.isEmpty) ? "Required" : null,
                                      ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildLabel("Target Semester"),
                  DropdownButtonFormField<int?>(
                    value: _selectedSemester,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: null, child: Text("All Semesters (Global)")),
                      ...[1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Semester $s"))),
                    ],
                    onChanged: (v) => setState(() => _selectedSemester = v),
                    decoration: _inputDecoration("Optional: Restrict to specific semester"),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Scheduled Date"),
                            GestureDetector(
                              onTap: () => _pickDateTime(isSchedule: true),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_month, size: 20, color: Colors.blueAccent),
                                    const SizedBox(width: 8),
                                    Text(
                                      _scheduledAt == null ? "Post Now" : DateFormat('MMM dd, HH:mm').format(_scheduledAt!),
                                      style: GoogleFonts.inter(fontSize: 14, color: _scheduledAt == null ? Colors.grey : (isDark ? Colors.white : Colors.black87)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel("Expiry Date"),
                            GestureDetector(
                              onTap: () => _pickDateTime(isSchedule: false),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.timer_off, size: 20, color: Colors.redAccent),
                                    const SizedBox(width: 8),
                                    Text(
                                      _expiresAt == null ? "Never" : DateFormat('MMM dd, HH:mm').format(_expiresAt!),
                                      style: GoogleFonts.inter(fontSize: 14, color: _expiresAt == null ? Colors.grey : (isDark ? Colors.white : Colors.black87)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _buildLabel("Content"),
                  TextFormField(
                    maxLines: 5,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: _inputDecoration("Write your announcement here..."),
                    validator: (v) => v!.isEmpty ? "Required" : null,
                    onSaved: (v) => _content = v!,
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Text("Post Announcement", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _pickDateTime({required bool isSchedule}) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;

    setState(() {
      final dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      if (isSchedule) {
        _scheduledAt = dateTime;
      } else {
        _expiresAt = dateTime;
      }
    });
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(color: isDark ? Colors.white24 : Colors.grey.shade400, fontSize: 14),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueAccent, width: 1)),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    final responseData = await _service.createAnnouncementWithResponse({
      'title': _title,
      'content': _content,
      'type': _type,
      'priority': _priority,
      'targets': [
        {'type': _targetType, 'value': _targetValue}
      ],
      'semester': _selectedSemester,
      'scheduled_at': _scheduledAt?.toIso8601String(),
      'expires_at': _expiresAt?.toIso8601String(),
    });

    if (mounted) {
      if (responseData['success'] == true) {
        Navigator.pop(context, true);
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseData['message'] ?? "Failed to create announcement.")),
        );
      }
    }
  }
}
