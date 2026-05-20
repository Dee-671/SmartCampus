import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/student_model.dart';
import '../../services/smart_api_service.dart';
import '../../widgets/student_list_item.dart';
import '../../config/app_config.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'marks_history_screen.dart';

class AssignMarksScreen extends StatefulWidget {
  final int? editAssignmentId;
  final Map<String, dynamic>? initialSubject;
  final String? initialTitle;
  final String? initialMaxMarks;
  final DateTime? initialDate;

  const AssignMarksScreen({
    super.key, 
    this.editAssignmentId,
    this.initialSubject,
    this.initialTitle,
    this.initialMaxMarks,
    this.initialDate,
  });

  @override
  _AssignMarksScreenState createState() => _AssignMarksScreenState();
}

class _AssignMarksScreenState extends State<AssignMarksScreen> {
  final SmartApiService _apiService = SmartApiService();
  List<Student> _students = [];
  bool _isLoading = true;
  
  int _selectedSemester = 6;
  String? _selectedClass;
  int? _selectedSubjectId;
  List<Map<String, dynamic>> _teacherSubjects = [];
  late TextEditingController _maxMarksController;
  late TextEditingController _titleController;
  DateTime _selectedDate = DateTime.now();
  
  @override
  void initState() {
    super.initState();
    _maxMarksController = TextEditingController(text: widget.initialMaxMarks ?? "100");
    _titleController = TextEditingController(text: widget.initialTitle ?? "Class Assessment");
    _selectedDate = widget.initialDate ?? DateTime.now();
    _loadTeacherData();
  }

  Future<void> _loadTeacherData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Get subjects assigned to this teacher
      final subRes = await _apiService.get(AppConfig.teacherSubjects);
      final subData = json.decode(subRes.body);
      
      bool isSuccess = subData['status'] == 'success' || subData['success'] == true;
      
      if (isSuccess) {
        setState(() {
           _teacherSubjects = subData['data'] is List ? List<Map<String, dynamic>>.from(subData['data']) : [];
           
           if (widget.initialSubject != null) {
              _selectedSemester = int.tryParse(widget.initialSubject!['semester']?.toString() ?? "6") ?? 6;
              _selectedClass = widget.initialSubject!['class_id']?.toString();
              final matches = _teacherSubjects.where(
                (s) => s['id'].toString() == widget.initialSubject!['id'].toString() || 
                       s['subject_id'].toString() == widget.initialSubject!['id'].toString()
              );
              _selectedSubjectId = matches.isNotEmpty ? int.tryParse((matches.first['id'] ?? matches.first['subject_id']).toString()) : null;
           }
        });
        
        if (_selectedSubjectId != null) {
          await _fetchStudents();
        } else {
          setState(() => _isLoading = false);
        }
      } else {
        throw Exception(subData['message'] ?? "Failed to load subjects");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchStudents() async {
    if (_selectedSubjectId == null || _selectedClass == null) return;
    
    setState(() => _isLoading = true);
    try {
      // Use teacher-specific endpoint that is authorized for teachers
      final targetClass = _selectedClass;
      final targetSem = _selectedSemester;
      final res = await _apiService.get("${AppConfig.teacherStudentsList}?class_id=$targetClass&semester=$targetSem");
      final data = json.decode(res.body);
      
      bool isSuccess = data['status'] == 'success' || data['success'] == true;
      
      if (isSuccess) {
        final List<dynamic> allStudents = data['data'] is List ? data['data'] : [];
        
        List<Student> students = allStudents
            .map((s) => Student.fromJson(s))
            .toList();

        // If editing, load existing marks
        if (widget.editAssignmentId != null) {
          final marksRes = await _apiService.get("${AppConfig.teacherMarksDetails}?id=${widget.editAssignmentId}");
          final marksData = json.decode(marksRes.body);
          debugPrint("ASSIGN_MARKS_SCREEN: Loaded marks JSON: ${marksRes.body}");
          if (marksData['status'] == 'success') {
            final List<dynamic> existingMarks = marksData['data'];
            for (var sIdx = 0; sIdx < students.length; sIdx++) {
              final student = students[sIdx];
              final markRecord = existingMarks.firstWhere(
                (m) {
                  final cleanM = m['student_id'].toString().replaceAll(RegExp(r'[Ss]'), '').replaceFirst(RegExp(r'^0+'), '').trim();
                  final cleanS = student.rollNumber.replaceAll(RegExp(r'[Ss]'), '').replaceFirst(RegExp(r'^0+'), '').trim();
                  return cleanM == cleanS && cleanM.isNotEmpty;
                },
                orElse: () => null
              );
              debugPrint("ASSIGN_MARKS_SCREEN: Matching student ${student.name} (${student.rollNumber}) with submissions -> $markRecord");
              if (markRecord != null) {
                students[sIdx] = student.copyWith(marks: double.tryParse(markRecord['marks_obtained'].toString()));
                debugPrint("ASSIGN_MARKS_SCREEN: Assigned marks to ${student.name} -> ${students[sIdx].marks}");
              }
            }
          }
        }
        
        setState(() {
          _students = students;
          _isLoading = false;
        });
      } else {
        throw Exception(data['message'] ?? "Failed to load students");
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Failed to fetch students: $e"),
          backgroundColor: Colors.redAccent,
        ));
      }
    }
  }

  Future<void> _saveMarks() async {
    if (_selectedSubjectId == null || _selectedClass == null) return;
    
    setState(() => _isLoading = true);
    try {
      final marksData = _students.map((s) => {
        'student_id': s.rollNumber,
        'marks': s.marks ?? 0.0
      }).toList();

      final payload = {
        if (widget.editAssignmentId != null) 'assignment_id': widget.editAssignmentId,
        'subject_id': _selectedSubjectId, 
        'class_id': _selectedClass,
        'title': _titleController.text,
        'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
        'semester': _selectedSemester,
        'max_marks': int.tryParse(_maxMarksController.text) ?? 100,
        'marks': marksData
      };

      final res = await _apiService.post(AppConfig.teacherSaveMarks, payload);
      final data = json.decode(res.body);

      if (data['status'] == 'success') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Marks updated successfully!"), backgroundColor: Colors.green),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to save marks: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(widget.editAssignmentId != null ? "Edit Marks" : "Assign Marks", 
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          if (widget.editAssignmentId == null)
            TextButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => MarksHistoryScreen()));
              },
              icon: const Icon(Icons.history, size: 18, color: Colors.indigo),
              label: const Text("History", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
        : _teacherSubjects.isEmpty
          ? Center(child: Text("No subjects assigned to you.", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)))
          : Column(
              children: [
                _buildHeader(isDark),
                Expanded(
                  child: _students.isEmpty
                    ? Center(child: Text("No students found for this class.", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey)))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _students.length,
                        itemBuilder: (context, index) {
                          final student = _students[index];
                          return StudentListItem(
                            name: student.name,
                            rollNumber: student.rollNumber,
                            marks: student.marks,
                            totalMarks: double.tryParse(_maxMarksController.text),
                            isMarksMode: true,
                            onMarksChanged: (newMarks) {
                              setState(() {
                                _students[index] = student.copyWith(marks: double.tryParse(newMarks));
                              });
                            },
                          );
                        },
                      ),
                ),
                _buildFooter(isDark),
              ],
            ),
    );
  }

  Widget _buildHeader(bool isDark) {
    // 1. Unique Classes for the selected semester
    final uniqueClasses = _teacherSubjects
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester)
        .map((a) => a['class_id'].toString())
        .toSet()
        .toList();
    uniqueClasses.sort();

    // 2. Unique Subjects for the selected semester & class
    final filteredAssignments = _teacherSubjects.where((a) => 
        int.tryParse(a['semester'].toString()) == _selectedSemester &&
        (_selectedClass == null || a['class_id'] == _selectedClass)
    ).toList();

    // Deduplicate subjects by ID
    final Map<int, Map<String, dynamic>> uniqueSubjectsMap = {};
    for (var a in filteredAssignments) {
      final id = int.tryParse((a['id'] ?? a['subject_id']).toString());
      if (id != null && !uniqueSubjectsMap.containsKey(id)) {
        uniqueSubjectsMap[id] = a;
      }
    }
    final filteredSubjects = uniqueSubjectsMap.values.toList();

    return Container(
      padding: const EdgeInsets.all(20),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Session Context",
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Semester Dropdown
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedSemester,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Sem $s", style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedSemester = val!;
                          _selectedClass = null;
                          _selectedSubjectId = null;
                          _students = [];
                        });
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Class Dropdown
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedClass,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      hint: Text("Class", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
                      items: uniqueClasses.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedClass = val;
                          _selectedSubjectId = null;
                          _students = [];
                        });
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Subject Dropdown
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedSubjectId,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      hint: Text("Subject", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
                      items: filteredSubjects.map((s) {
                        final id = int.tryParse((s['id'] ?? s['subject_id']).toString()) ?? 0;
                        return DropdownMenuItem<int>(
                          value: id, 
                          child: Text(s['name'], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() => _selectedSubjectId = val);
                        _fetchStudents();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Assignment Title",
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titleController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: "e.g. Homework 1",
                        filled: true,
                        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Fixed Marks (Total)",
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _maxMarksController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: "e.g. 100",
                        filled: true,
                        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text(
                    "Date of Assignment",
                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16, color: isDark ? Colors.white70 : Colors.black54),
                          const SizedBox(width: 8),
                          Text(DateFormat('yyyy-MM-dd').format(_selectedDate), 
                              style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "Student Marks",
                    style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                  ),
                  Text(
                    "${_students.length} Students",
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: _students.isEmpty ? null : _saveMarks,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.indigo,
            disabledBackgroundColor: Colors.grey.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: Text(
            "Submit All Marks",
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
