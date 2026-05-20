import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/student_model.dart';
import '../../services/enhanced_attendance_service.dart';
import '../../services/live_attendance_service.dart';
import '../../services/smart_api_service.dart';
import 'dart:convert';

class TakeAttendanceScreen extends StatefulWidget {
  const TakeAttendanceScreen({super.key});

  @override
  _TakeAttendanceScreenState createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final EnhancedAttendanceService _enhancedService = EnhancedAttendanceService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  final SmartApiService _api = SmartApiService();
  
  List<dynamic> _students = [];
  bool _isLoading = true;
  
  int? _selectedAssignmentId;
  String? _selectedClass;
  int? _selectedSubjectId;
  String? _selectedSubjectName;
  int _selectedSemester = 6;
  
  List<dynamic> _assignments = [];
  
  final List<String> _predefinedSlots = [
    "09:00 - 10:00", "10:00 - 11:00", "11:00 - 12:00",
    "12:00 - 01:00", "02:00 - 03:00", "03:00 - 04:00"
  ];
  String? _selectedTimeSlot;
  final TextEditingController _customSlotController = TextEditingController();
  bool _isCustomSlot = false;

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  String _sessionType = 'Regular';
  bool _includeInPercentage = true;
  final List<String> _sessionTypes = ['Regular', 'Mass Bunk', 'Holiday', 'Exam', 'Viva', 'Practical'];

  // Self-Marking Toggle
  bool _allowSelfMarking = false;
  int _selfMarkingDuration = 10;

  @override
  void initState() {
    super.initState();
    _loadTeacherContext();
  }

  Future<void> _loadTeacherContext({bool showSnackbar = false}) async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final userId = int.tryParse(prefs.getString("studentId") ?? "0") ?? 0;
    
    final result = await _liveService.getTeacherContext(userId);
    if (result['success'] == true && result['data'] != null && (result['data'] as List).isNotEmpty) {
      setState(() {
        _assignments = result['data'];
        
        // We don't auto-select anymore to allow separate dropdowns to work
        if (_selectedClass != null && !_assignments.any((a) => a['class_id'] == _selectedClass && a['semester'] == _selectedSemester)) {
            _selectedClass = null;
            _selectedSubjectId = null;
            _selectedSubjectName = null;
        }
        
        _isLoading = false;
      });
      if (_selectedClass != null) _fetchStudents(_selectedClass!);
      if (showSnackbar) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Assignments refreshed successfully")));
      }
    } else {
      setState(() => _isLoading = false);
      if (showSnackbar && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No assignments found. Please check with Admin.")));
      }
    }
  }

  Future<void> _fetchStudents(String classId) async {
    setState(() => _isLoading = true);
    final response = await _api.get("students/teacher?class_id=$classId&semester=$_selectedSemester");
    final data = json.decode(response.body);
    if (data['success'] == true) {
      setState(() {
        final String status = (_sessionType == 'Mass Bunk' || _sessionType == 'Holiday') ? 'Absent' : 'Present';
        _students = data['data'].map((s) => {
          ...s,
          'status': status
        }).toList();
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  
  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
        // Update the controller for compatibility
        _customSlotController.text = "${_startTime.format(context)} - ${_endTime.format(context)}";
      });
    }
  }

  void _cycleStatus(int index) {
    if (_sessionType == 'Holiday' || _sessionType == 'Mass Bunk') return;

    setState(() {
      String current = _students[index]['status'];
      if (current == 'Present') {
        _students[index]['status'] = 'Absent';
      } else if (current == 'Absent') {
        _students[index]['status'] = 'Late';
      } else {
        _students[index]['status'] = 'Present';
      }
    });
  }

  Future<void> _saveAttendance() async {
    if (_selectedSubjectId == null || _selectedClass == null || (_selectedTimeSlot == null && !_isCustomSlot)) {
      _showError("Please fill all fields");
      return;
    }

    if (_allowSelfMarking) {
      _initiateSelfMarking();
      return;
    }

    final String slot = _isCustomSlot ? _customSlotController.text : _selectedTimeSlot!;
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    setState(() => _isLoading = true);
    
    try {
      final result = await _enhancedService.createSession(
        subjectId: _selectedSubjectId!,
        classId: _selectedClass!,
        semester: _selectedSemester ?? 1,
        date: dateStr,
        timeSlot: slot,
        records: _students.map((s) => {
          'student_id': s['student_id'],
          'status': s['status']
        }).toList(),
        sessionType: _sessionType,
        includeInPercentage: _includeInPercentage ? 1 : 0,
      );

      if (result['success'] == true || result['message']?.contains('successfully')) {
        _showSuccess("Attendance (${_sessionType}) saved successfully!");
        Navigator.pop(context);
      } else {
        _showError(result['message'] ?? "Failed to save attendance");
      }
    } catch (e) {
      _showError("Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _initiateSelfMarking() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = int.parse(prefs.getString("studentId") ?? "0");
      
      // Get location (relaxed mode doesn't strictly need it, but we store it)
      // If geolocator fails, we use 0.0, 0.0
      double lat = 0;
      double lng = 0;
      try {
        Position pos = await Geolocator.getCurrentPosition();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch(_) {}

      final result = await _liveService.startSession(
        userId: userId,
        subjectId: _selectedSubjectId!,
        classId: _selectedClass!,
        semester: _selectedSemester ?? 1,
        classroomNo: "Regular Class",
        lat: lat,
        lng: lng,
        durationMinutes: _selfMarkingDuration,
        markingMode: 'Relaxed',
        source: 'RegularModule',
      );

      if (result['success'] == true) {
        _showSuccess("Self-Marking Session Started! Students have $_selfMarkingDuration mins.");
        Navigator.pop(context);
      } else {
        _showError(result['message'] ?? "Failed to start self-marking");
      }
    } catch(e) {
      _showError("Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Smart Attendance", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.indigo),
            onPressed: () => _loadTeacherContext(showSnackbar: true),
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(isDark)),
              if (_sessionType == 'Holiday' || _sessionType == 'Mass Bunk')
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildStatusOverlay(isDark),
                )
              else if (_students.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text("Select a subject to load students", style: TextStyle(color: isDark ? Colors.grey.shade600 : Colors.grey.shade400))),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final student = _students[index];
                        final status = student['status'];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: ListTile(
                            title: Text(student['name'], style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            subtitle: Text("Roll: ${student['student_id']}", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                            trailing: InkWell(
                              onTap: () => _cycleStatus(index),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(status).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: _getStatusColor(status))
                                ),
                                child: Text(
                                  status, 
                                  style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold)
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      childCount: _students.length,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
      bottomNavigationBar: _isLoading ? null : _buildFooter(isDark),
    );
  }

  Widget _buildStatusOverlay(bool isDark) {
    final isBunk = _sessionType == 'Mass Bunk';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isBunk ? Icons.cancel_outlined : Icons.event_available, 
            size: 80, 
            color: isBunk ? Colors.redAccent : Colors.amber
          ),
          const SizedBox(height: 16),
          Text(
            isBunk ? "Mass Bunk / Cancelled" : "Public Holiday / Break", 
            style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)
          ),
          Text(
            isBunk 
              ? (_includeInPercentage ? "This session affects your attendance %." : "This session is cancelled and won't affect attendance %.")
              : "Regular marking is disabled for this session.", 
            style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 13)
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Present': return Colors.green;
      case 'Absent': return Colors.red;
      case 'Late': return Colors.orange;
      default: return Colors.grey;
    }
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Theme.of(context).cardColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildContextSelectors(isDark),
          const SizedBox(height: 12),
          _buildSessionTypeRow(isDark),
          const SizedBox(height: 12),
          Text("Session Context", style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.indigo)),
          const SizedBox(height: 8),
          _buildTimeSlotSelector(isDark),
          const SizedBox(height: 16),
          if (_sessionType != 'Holiday' && _sessionType != 'Mass Bunk') ...[
            _buildSelfMarkingSection(isDark),
            const SizedBox(height: 16),
          ],
          if (_students.isNotEmpty && _sessionType != 'Holiday' && _sessionType != 'Mass Bunk' && !_allowSelfMarking)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Student List (${_students.length})", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              TextButton(
                onPressed: () {
                  final allPresent = _students.any((s) => s['status'] != 'Present');
                  setState(() {
                    for (var s in _students) {
                      s['status'] = allPresent ? 'Present' : 'Absent';
                    }
                  });
                },
                child: Text(_students.any((s) => s['status'] != 'Present') ? "Mark All Present" : "Mark All Absent"),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelfMarkingSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _allowSelfMarking ? Colors.indigo.withOpacity(0.05) : (isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _allowSelfMarking ? Colors.indigo.withOpacity(0.2) : (isDark ? Colors.white10 : Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.touch_app_outlined, color: Colors.indigo),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Allow Self-Marking", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)),
                    Text("Students mark themselves via app", style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ),
              Switch(
                value: _allowSelfMarking, 
                onChanged: (val) => setState(() => _allowSelfMarking = val),
                activeColor: Colors.indigo,
              ),
            ],
          ),
          if (_allowSelfMarking) ...[
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Marking Window", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDark ? Colors.white : Colors.black87)),
                Text("$_selfMarkingDuration min", style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
              ],
            ),
            Slider(
              value: _selfMarkingDuration.toDouble(),
              min: 5,
              max: 30,
              divisions: 5,
              activeColor: Colors.indigo,
              onChanged: (val) => setState(() => _selfMarkingDuration = val.toInt()),
            ),
          ],
        ],
      ),
    );
  }


  Widget _buildSessionTypeRow(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _sessionType,
                isExpanded: true,
                dropdownColor: Theme.of(context).cardColor,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                items: _sessionTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (val) {
                  setState(() {
                    _sessionType = val!;
                    if (_sessionType == 'Mass Bunk') {
                      for (var s in _students) s['status'] = 'Absent';
                      _includeInPercentage = false;
                      _allowSelfMarking = false;
                    } else if (_sessionType == 'Holiday') {
                      _includeInPercentage = false;
                      _allowSelfMarking = false;
                    } else if (_sessionType == 'Exam' || _sessionType == 'Viva') {
                      _includeInPercentage = false; 
                      _allowSelfMarking = false;
                    } else {
                      _includeInPercentage = true;
                    }
                  });
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          children: [
            Text("Count in %", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
            Checkbox(
              value: _includeInPercentage, 
              onChanged: (val) => setState(() => _includeInPercentage = val!),
              activeColor: Colors.indigo,
            ),
          ],
        )
      ],
    );
  }

  Widget _buildContextSelectors(bool isDark) {
    // 1. Semester Dropdown
    final semesterSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedSemester,
          isExpanded: true,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          onChanged: (val) {
            setState(() {
              _selectedSemester = val!;
              _selectedClass = null;
              _selectedSubjectId = null;
              _selectedSubjectName = null;
              _students = [];
            });
          },
          items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Semester $s"))).toList(),
        ),
      ),
    );

    // 2. Class Dropdown (Filtered by Semester)
    final availableClasses = _assignments
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester)
        .map((a) => a['class_id'].toString())
        .toSet()
        .toList();
    availableClasses.sort();

    final classSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedClass,
          isExpanded: true,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Select Class", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
          onChanged: (val) {
            setState(() {
              _selectedClass = val;
              _selectedSubjectId = null;
              _selectedSubjectName = null;
              _students = [];
            });
            if (val != null) _fetchStudents(val);
          },
          items: availableClasses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        ),
      ),
    );

    // 3. Subject Dropdown (Filtered by Semester and Class)
    final filteredAssignments = _assignments
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester && a['class_id'] == _selectedClass)
        .toList();

    // Deduplicate subjects by ID
    final Map<int, dynamic> uniqueSubjectsMap = {};
    for (var a in filteredAssignments) {
      final id = int.tryParse(a['subject_id'].toString());
      if (id != null && !uniqueSubjectsMap.containsKey(id)) {
        uniqueSubjectsMap[id] = a;
      }
    }
    final availableSubjects = uniqueSubjectsMap.values.toList();

    final subjectSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedSubjectId,
          isExpanded: true,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Select Subject", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
          onChanged: (val) {
            final sub = availableSubjects.firstWhere((a) => int.tryParse(a['subject_id'].toString()) == val);
            setState(() {
              _selectedSubjectId = val;
              _selectedSubjectName = sub['name'];
              _selectedAssignmentId = int.tryParse(sub['assignment_id'].toString());
            });
          },
          items: availableSubjects.map((s) {
            final id = int.tryParse(s['subject_id'].toString()) ?? 0;
            return DropdownMenuItem<int>(
              value: id,
              child: Text(s['name']),
            );
          }).toList(),
        ),
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: semesterSelector),
            const SizedBox(width: 12),
            Expanded(child: classSelector),
          ],
        ),
        const SizedBox(height: 12),
        subjectSelector,
      ],
    );
  }

  Widget _buildTimeSlotSelector(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _isCustomSlot 
            ? Row(
                children: [
                   Expanded(child: _buildTimeBox("Start", _startTime, true, isDark)),
                   const Padding(
                     padding: EdgeInsets.symmetric(horizontal: 8),
                     child: Text("-", style: TextStyle(fontWeight: FontWeight.bold)),
                   ),
                   Expanded(child: _buildTimeBox("End", _endTime, false, isDark)),
                ],
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedTimeSlot,
                    isExpanded: true,
                    dropdownColor: Theme.of(context).cardColor,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    hint: Text("Select Slot", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
                    onChanged: (val) => setState(() => _selectedTimeSlot = val),
                    items: _predefinedSlots.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  ),
                ),
              ),
        ),
        const SizedBox(width: 10),
        IconButton(
          onPressed: () {
            setState(() {
              _isCustomSlot = !_isCustomSlot;
              if (_isCustomSlot) {
                _customSlotController.text = "${_startTime.format(context)} - ${_endTime.format(context)}";
              }
            });
          },
          icon: Icon(_isCustomSlot ? Icons.list : Icons.edit, color: Colors.indigo),
        )
      ],
    );
  }

  Widget _buildTimeBox(String label, TimeOfDay time, bool isStart, bool isDark) {
    return InkWell(
      onTap: () => _selectTime(context, isStart),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))
          ]
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.access_time, size: 14, color: Colors.indigo),
                const SizedBox(width: 4),
                Text(
                  time.format(context),
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.indigo),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 10, offset: const Offset(0, -2))]),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: (_selectedAssignmentId == null || ((_students.isEmpty && _sessionType != 'Holiday' && _sessionType != 'Mass Bunk') && !_allowSelfMarking)) ? null : _saveAttendance,
          style: ElevatedButton.styleFrom(
            backgroundColor: _allowSelfMarking ? Colors.green : Colors.indigo,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0
          ),
          child: Text(
            _allowSelfMarking ? "Open Self-Marking Window" : "Finalize Session", 
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)
          ),
        ),
      ),
    );
  }
}
