import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/enhanced_attendance_service.dart';
import 'edit_session_screen.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/enhanced_attendance_service.dart';
import '../../services/live_attendance_service.dart';
import 'edit_session_screen.dart';

class ManageSessionsScreen extends StatefulWidget {
  const ManageSessionsScreen({super.key});

  @override
  State<ManageSessionsScreen> createState() => _ManageSessionsScreenState();
}

class _ManageSessionsScreenState extends State<ManageSessionsScreen> {
  final EnhancedAttendanceService _attendanceService = EnhancedAttendanceService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  
  bool _isLoading = true;
  List<dynamic> _sessions = [];
  Map<int, List<dynamic>> _sessionStudents = {};
  Set<int> _loadingSessionDetails = {};
  
  // Filter state
  List<dynamic> _assignments = [];
  String? _selectedClass;
  int _selectedSemester = 6;
  String? _selectedSubject;
  DateTime _selectedDate = DateTime.now();
  
  final List<DateTime> _dates = List.generate(14, (i) => DateTime.now().subtract(Duration(days: i)));

  @override
  void initState() {
    super.initState();
    _loadTeacherContext();
  }

  Future<void> _loadTeacherContext() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = int.tryParse(prefs.getString("studentId") ?? "0") ?? 0;
    
    final result = await _liveService.getTeacherContext(userId);
    if (result['success'] == true) {
      setState(() {
        _assignments = result['data'] ?? [];
      });
    }
    _fetchSessions();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.indigo,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _fetchSessions();
    }
  }

  Future<void> _fetchSessionDetails(int sessionId, String source) async {
    if (_sessionStudents.containsKey(sessionId)) return;
    
    setState(() => _loadingSessionDetails.add(sessionId));
    try {
      final data = await _attendanceService.getSessionDetails(sessionId, source: source);
      if (data != null && data['attendance'] != null) {
        setState(() {
          _sessionStudents[sessionId] = data['attendance'];
        });
      }
    } catch (e) {
      _showError("Error fetching details: $e");
    } finally {
      setState(() => _loadingSessionDetails.remove(sessionId));
    }
  }

  Future<void> _fetchSessions() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final data = await _attendanceService.getTeacherSessions(
        classId: _selectedClass,
        semester: _selectedSemester,
        subjectId: _selectedSubject,
        date: dateStr
      );
      setState(() {
        _sessions = data;
        _isLoading = false;
      });
    } catch (e) {
      _showError("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteSession(int sessionId, String source) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Session"),
        content: const Text("Are you sure you want to delete this session and all its records?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _attendanceService.deleteSession(sessionId, source: source);
      if (result['success'] == true) {
        _fetchSessions();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Session deleted")));
      } else {
        _showError(result['message'] ?? "Delete failed");
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Attendance Records", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          IconButton(
            onPressed: () => _selectDate(context), 
            icon: Icon(Icons.calendar_month_outlined, color: isDark ? Colors.indigo.shade300 : Colors.indigo)
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedClass = null;
                _selectedSemester = 6;
                _selectedSubject = null;
                _selectedDate = DateTime.now();
              });
              _fetchSessions();
            }, 
            icon: Icon(Icons.clear_all, color: isDark ? Colors.indigo.shade300 : Colors.indigo)
          )
        ],
      ),
      body: Column(
        children: [
          _buildFilters(isDark),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _sessions.isEmpty 
                ? _buildEmptyState(isDark)
                : _buildSessionsList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(bool isDark) {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          _buildHorizontalCalendar(isDark),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildContextSelectors(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalCalendar(bool isDark) {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _dates.length,
        reverse: true, // Show newest on left
        itemBuilder: (context, index) {
          final date = _dates[index];
          final isSelected = DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(_selectedDate);
          
          return GestureDetector(
            onTap: () {
              setState(() => _selectedDate = date);
              _fetchSessions();
            },
            child: Container(
              width: 65,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? Colors.indigo : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSelected ? Colors.indigo : (isDark ? Colors.white10 : Colors.grey.shade200)),
                boxShadow: isSelected ? [BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('EEE').format(date).toUpperCase(), style: TextStyle(color: isSelected ? Colors.white70 : (isDark ? Colors.white38 : Colors.grey), fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(DateFormat('dd').format(date), style: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black87), fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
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
              _selectedSubject = null;
            });
            _fetchSessions();
          },
          items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Sem $s", style: const TextStyle(fontSize: 12)))).toList(),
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
          hint: Text("All Classes", style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.black38)),
          onChanged: (val) {
            setState(() {
              _selectedClass = val;
              _selectedSubject = null;
            });
            _fetchSessions();
          },
          items: [
             DropdownMenuItem<String>(value: null, child: Text("All Classes", style: const TextStyle(fontSize: 12))),
             ...availableClasses.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12)))),
          ],
        ),
      ),
    );

    // 3. Subject Dropdown (Filtered by Semester and Class)
    final availableSubjects = _assignments
        .where((a) => 
            int.tryParse(a['semester'].toString()) == _selectedSemester && 
            (_selectedClass == null || a['class_id'] == _selectedClass)
        ).toList();

    final subjectSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSubject,
          isExpanded: true,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("All Subjects", style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.black38)),
          onChanged: (val) {
            setState(() => _selectedSubject = val);
            _fetchSessions();
          },
          items: [
            DropdownMenuItem<String>(value: null, child: Text("All Subjects", style: const TextStyle(fontSize: 12))),
            ...availableSubjects.map((s) => DropdownMenuItem(value: s['subject_id'].toString(), child: Text(s['name'], style: const TextStyle(fontSize: 12)))),
          ],
        ),
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 2, child: semesterSelector),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: classSelector),
          ],
        ),
        const SizedBox(height: 8),
        subjectSelector,
      ],
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy_rounded, size: 80, color: isDark ? Colors.white10 : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            _selectedClass == null && _selectedSubject == null 
              ? "No sessions on this date"
              : "No matches for selected filters", 
            style: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontSize: 14)
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              setState(() {
                _selectedClass = null;
                _selectedSubject = null;
              });
              _fetchSessions();
            },
            child: const Text("Clear Filters"),
          )
        ],
      ),
    );
  }

  Widget _buildSessionsList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _sessions.length,
      itemBuilder: (context, index) {
        final session = _sessions[index];
        final source = session['source'] ?? 'Manual';
        final sessionType = session['type'] ?? 'Regular';
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
          child: ExpansionTile(
            onExpansionChanged: (expanded) {
              if (expanded) _fetchSessionDetails(int.parse(session['id'].toString()), source);
            },
            iconColor: isDark ? Colors.white : Colors.indigo,
            collapsedIconColor: isDark ? Colors.white70 : Colors.grey,
            shape: const RoundedRectangleBorder(side: BorderSide.none),
            collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
            leading: _getSessionIcon(sessionType, source),
            title: Text(session['subject_name'] ?? "Subject", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black87)),
            subtitle: Text("${session['class_id']} • ${session['time_slot']}", style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 12)),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _infoItem("Attendance", "${session['present_count']} / ${session['total_students']}", isDark),
                        _infoItem("Type", sessionType, isDark),
                        _infoItem("Percentage %", session['include_in_percentage'] == 1 ? "Included" : "Excluded", isDark),
                      ],
                    ),
                    const Divider(height: 32),
                    Text("Session Records", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 12),
                    _buildStudentRecords(int.parse(session['id'].toString()), source, isDark),
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _deleteSession(int.parse(session['id'].toString()), source), 
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                          label: const Text("Delete", style: TextStyle(color: Colors.red)),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => EditSessionScreen(sessionId: int.parse(session['id'].toString()), source: source)));
                            _fetchSessions();
                          }, 
                          icon: const Icon(Icons.edit_note, size: 20, color: Colors.white),
                          label: const Text("Manage Records", style: TextStyle(color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo, 
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _getSessionIcon(String type, String source) {
    Color color;
    IconData icon;
    if (source == 'GPS') {
      color = Colors.teal;
      icon = Icons.location_on_outlined;
    } else {
      switch (type) {
        case 'Mass Bunk': color = Colors.red; icon = Icons.cancel_outlined; break;
        case 'Holiday': color = Colors.amber; icon = Icons.event_available; break;
        case 'Exam': color = Colors.purple; icon = Icons.assignment_outlined; break;
        default: color = Colors.indigo; icon = Icons.class_outlined;
      }
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _infoItem(String label, String value, bool isDark) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
      ],
    );
  }

  Widget _buildStudentRecords(int sessionId, String source, bool isDark) {
    if (_loadingSessionDetails.contains(sessionId)) {
      return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2)));
    }

    final students = _sessionStudents[sessionId];
    if (students == null || students.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text("No records available", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontSize: 12))),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: students.length,
      separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? Colors.white10 : Colors.grey.shade200),
      itemBuilder: (context, index) {
        final s = students[index];
        final isPresent = s['status'] == 'Present' || s['status'] == 'Late';
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                child: Text("${index + 1}", style: TextStyle(fontSize: 10, color: isDark ? Colors.white70 : Colors.blueGrey)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s['student_name'] ?? "Student", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: isDark ? Colors.white : Colors.black87)),
                    Text("ID: ${s['student_id']}", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500, fontSize: 11)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () async {
                  final newStatus = isPresent ? 'Absent' : 'Present';
                  // Optimistic update
                  setState(() {
                    s['status'] = newStatus;
                  });
                  
                  try {
                    final res = await _attendanceService.updateSession(
                      sessionId: sessionId,
                      source: source,
                      records: [{'student_id': s['student_id'], 'status': newStatus}]
                    );
                    
                    if (res['success'] == true) {
                      _fetchSessions(); // Refresh summary counts
                    } else {
                      _showError(res['message'] ?? "Update failed");
                      _fetchSessionDetails(sessionId, source); // Rollback on error
                    }
                  } catch (e) {
                    _showError("Connection error: $e");
                    _fetchSessionDetails(sessionId, source);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPresent ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: (isPresent ? Colors.green : Colors.red).withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(isPresent ? Icons.check_circle : Icons.cancel, size: 14, color: isPresent ? Colors.green : Colors.red),
                      const SizedBox(width: 4),
                      Text(
                        s['status'],
                        style: TextStyle(
                          color: isPresent ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
