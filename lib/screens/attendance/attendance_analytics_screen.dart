import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/enhanced_attendance_service.dart';
import '../../services/live_attendance_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceAnalyticsScreen extends StatefulWidget {
  const AttendanceAnalyticsScreen({super.key});

  @override
  State<AttendanceAnalyticsScreen> createState() => _AttendanceAnalyticsScreenState();
}

class _AttendanceAnalyticsScreenState extends State<AttendanceAnalyticsScreen> {
  final EnhancedAttendanceService _attendanceService = EnhancedAttendanceService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  
  bool _isLoading = true;
  List<dynamic> _analyticsData = [];
  List<dynamic> _assignments = [];
  
  String? _selectedClass;
  int? _selectedAssignmentId;
  int? _selectedSubjectId;
  int _selectedSemester = 6;

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  Future<void> _loadContext() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = int.tryParse(prefs.getString("studentId") ?? "0") ?? 0;
    
    try {
      final result = await _liveService.getTeacherContext(userId);
      if (result['success'] == true && mounted) {
        setState(() {
          _assignments = result['data'] is List ? result['data'] : [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAnalytics() async {
    if (_selectedClass == null || _selectedSubjectId == null) return;
    
    setState(() => _isLoading = true);
    try {
      // Find the semester for the selected assignment
      int? semester;
      try {
        final assignment = _assignments.firstWhere((a) => a['subject_id'] == _selectedSubjectId && a['class_id'] == _selectedClass);
        semester = assignment['semester'];
      } catch (_) {}

      final data = await _attendanceService.getAnalytics(_selectedClass!, semester, _selectedSubjectId!);
      setState(() {
        _analyticsData = data;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _isLoading = false);
    }
  }

  void _showStudentDetails(Map<String, dynamic> student) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _StudentDetailSheet(
        student: student,
        subjectId: _selectedSubjectId!,
        semester: _assignments.firstWhere((a) => a['subject_id'] == _selectedSubjectId && a['class_id'] == _selectedClass)['semester'] ?? 1,
        attendanceService: _attendanceService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Attendance Analytics", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
      ),
      body: Column(
        children: [
          _buildSelectors(isDark),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _analyticsData.isEmpty 
                ? Center(child: Text("Select a subject to view analytics", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade400)))
                : _buildAnalyticsList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectors(bool isDark) {
    // 1. Semester Dropdown
    final semesterSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedSemester,
          isExpanded: true,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          onChanged: (val) {
            setState(() {
              _selectedSemester = val!;
              _selectedClass = null;
              _selectedSubjectId = null;
              _selectedAssignmentId = null;
              _analyticsData = [];
            });
          },
          items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Semester $s", style: const TextStyle(fontSize: 13)))).toList(),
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
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedClass,
          isExpanded: true,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Select Class", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
          onChanged: (val) {
            setState(() {
              _selectedClass = val;
              _selectedSubjectId = null;
              _selectedAssignmentId = null;
              _analyticsData = [];
            });
          },
          items: availableClasses.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
        ),
      ),
    );

    // 3. Subject Dropdown (Filtered by Semester and Class)
    final availableSubjects = _assignments
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester && a['class_id'] == _selectedClass)
        .toList();

    final subjectSelector = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedSubjectId,
          isExpanded: true,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Select Subject", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
          onChanged: (val) {
            setState(() {
              _selectedSubjectId = val;
              try {
                final assignment = availableSubjects.firstWhere(
                  (a) => int.tryParse(a['subject_id'].toString()) == val,
                  orElse: () => null
                );
                if (assignment != null) {
                  _selectedAssignmentId = int.tryParse(assignment['assignment_id'].toString());
                }
              } catch (_) {}
            });
            _fetchAnalytics();
          },
          items: availableSubjects.map((s) => DropdownMenuItem<int>(
            value: int.tryParse(s['subject_id'].toString()),
            child: Text(s['name'], style: const TextStyle(fontSize: 13)),
          )).toList(),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Analytical Context", style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.indigo)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(flex: 2, child: semesterSelector),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: classSelector),
            ],
          ),
          const SizedBox(height: 12),
          subjectSelector,
        ],
      ),
    );
  }

  Widget _buildAnalyticsList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _analyticsData.length,
      itemBuilder: (context, index) {
        final student = _analyticsData[index];
        final double percentage = double.tryParse(student['percentage'].toString()) ?? 0.0;
        final bool isLow = percentage < 75.0;

        return InkWell(
          onTap: () => _showStudentDetails(student),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.02), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student['name'] ?? "Student", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                      const SizedBox(height: 4),
                      Text("Roll ID: ${student['student_id']}", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "$percentage%",
                      style: GoogleFonts.inter(
                        fontSize: 18, 
                        fontWeight: FontWeight.bold, 
                        color: isLow ? Colors.red : Colors.green
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${student['attended']} / ${student['total_classes']} Classes",
                      style: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontSize: 11),
                    ),
                    if (isLow)
                    const Padding(
                      padding: EdgeInsets.only(top: 4.0),
                      child: Text("LOW ATTENDANCE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 9)),
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StudentDetailSheet extends StatelessWidget {
  final Map<String, dynamic> student;
  final int subjectId;
  final int semester;
  final EnhancedAttendanceService attendanceService;

  const _StudentDetailSheet({
    required this.student,
    required this.subjectId,
    required this.semester,
    required this.attendanceService,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: isDark ? Colors.white24 : Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student['name'], style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      Text("Detailed Attendance Analysis", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text("${student['percentage']}%", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: attendanceService.getStudentHistory(
                studentId: student['student_id'],
                subjectId: subjectId,
                semester: semester,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Text("No detailed records found", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey)));
                }

                final records = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final r = records[index];
                    final isPresent = r['status'] == 'Present' || r['status'] == 'Late';
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (isPresent ? Colors.green : Colors.red).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isPresent ? Icons.check_circle_outline : Icons.cancel_outlined,
                              color: isPresent ? Colors.green : Colors.red,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(DateFormat('MMM dd, yyyy').format(DateTime.parse(r['date'])), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                                Text(r['time_slot'] ?? "Regular Class", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(
                            r['status'],
                            style: TextStyle(
                              color: isPresent ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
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
