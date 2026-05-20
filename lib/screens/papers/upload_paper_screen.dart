import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/question_paper_service.dart';
import '../../models/question_paper_model.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../services/live_attendance_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UploadPaperScreen extends StatefulWidget {
  final QuestionPaper? paper;
  const UploadPaperScreen({super.key, this.paper});

  @override
  _UploadPaperScreenState createState() => _UploadPaperScreenState();
}

class _UploadPaperScreenState extends State<UploadPaperScreen> {
  final QuestionPaperService _paperService = QuestionPaperService();
  final _formKey = GlobalKey<FormState>();
  
  String _title = '';
  int? _selectedSubjectId;
  String? _selectedClassId;
  int _semester = 1;
  int _year = DateTime.now().year;
  String _examType = 'Mid-term';
  int _totalMarks = 100;
  int _durationMinutes = 180;
  String? _filePath;
  bool _isUploading = false;
  bool _isParsing = false;
  bool _isFetchingContext = true;
  List<dynamic> _subjects = [];
  List<dynamic> _classes = [];

  final LiveAttendanceService _attendanceService = LiveAttendanceService();

  List<int> _allowedYears = [];

  @override
  void initState() {
    super.initState();
    _generateYearList();
    if (widget.paper != null) {
      _title = widget.paper!.title;
      _selectedSubjectId = widget.paper!.subjectId;
      _selectedClassId = widget.paper!.classId;
      _semester = widget.paper!.semester;
      _year = widget.paper!.year;
      _examType = widget.paper!.examType;
      _totalMarks = widget.paper!.totalMarks;
      _durationMinutes = widget.paper!.durationMinutes;
      _isFetchingContext = false;
    } else {
      _initDefaultSemester();
    }
  }

  Future<void> _initDefaultSemester() async {
    // 1. Discovery phase: load everything to see available semesters
    await _loadContext();
    
    if (_subjects.isNotEmpty) {
      // 2. Identification phase: Find the most relevant semester
      int firstSem = _subjects[0]['semester'] ?? 1;
      setState(() {
        _semester = firstSem;
      });
      // 3. Filtering phase: reload context restricted to that semester for a clean UI
      _loadContext(semester: firstSem);
    }
  }

  void _generateYearList() {
    final currentYear = DateTime.now().year;
    // Include current year and past 5 years
    _allowedYears = List.generate(6, (index) => currentYear - index);
    _year = currentYear;
  }

  Future<void> _loadContext({int? semester}) async {
    setState(() => _isFetchingContext = true);
    final prefs = await SharedPreferences.getInstance();
    final String userIdStr = prefs.getString("studentId") ?? "0";
    final int userId = int.tryParse(userIdStr) ?? 0;

    final res = await _attendanceService.getTeacherContext(userId, semester: semester);
    if (res['success'] == true) {
      if (mounted) {
        setState(() {
          final List<dynamic> fetched = res['data'] ?? [];
          _subjects = fetched;
          
          // Re-map classes from assignments to ensure consistency
          _classes = fetched.map((s) => s['class_id']).toSet().toList();
          
          _isFetchingContext = false;
          
          if (_subjects.isNotEmpty) {
             _selectedSubjectId = _subjects[0]['subject_id'];
             _selectedClassId = _subjects[0]['class_id'];
          } else {
             _selectedSubjectId = null;
             _selectedClassId = null;
          }
        });
      }
    } else {
      if (mounted) setState(() => _isFetchingContext = false);
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'png'],
    );

    if (result != null) {
      setState(() {
        _filePath = result.files.single.path;
      });
    }
  }

  Future<void> _handleUpload() async {
    if (widget.paper == null && _filePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a question paper file first."), backgroundColor: Colors.orange));
      return;
    }

    if (!_formKey.currentState!.validate() || _selectedSubjectId == null || _selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please complete all required fields.")));
      return;
    }

    _formKey.currentState!.save();
    setState(() => _isUploading = true);

    dynamic result;
    if (widget.paper != null) {
      result = await _paperService.updatePaper(
        id: widget.paper!.id,
        data: {
          'subject_id': _selectedSubjectId,
          'title': _title,
          'class_id': _selectedClassId,
          'semester': _semester,
          'year': _year,
          'exam_type': _examType,
          'total_marks': _totalMarks,
          'duration_minutes': _durationMinutes,
        },
        filePath: _filePath,
      );
    } else {
      result = await _paperService.uploadPaper(
        subjectId: _selectedSubjectId!,
        title: _title,
        classId: _selectedClassId!,
        semester: _semester,
        year: _year,
        examType: _examType,
        totalMarks: _totalMarks,
        durationMinutes: _durationMinutes,
        filePath: _filePath!,
      );
    }

    if (mounted) {
      setState(() => _isUploading = false);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? "Action successful!"), 
          backgroundColor: Colors.green
        ));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? "Operation failed. Please try again."), 
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(label: "RETRY", textColor: Colors.white, onPressed: _handleUpload),
        ));
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.paper != null ? "Edit Question Paper" : "Upload Question Paper", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        leading: const BackButton(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFileUploadZone(),
              const SizedBox(height: 32),
              _buildSectionTitle("Paper Details"),
              const SizedBox(height: 16),
              if (_isFetchingContext)
                const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()))
              else ...[
                DropdownButtonFormField<int>(
                  value: _selectedSubjectId,
                  dropdownColor: Theme.of(context).cardColor,
                  style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                  decoration: _inputDecoration("Subject", Icons.book_rounded),
                  items: widget.paper != null 
                    ? [DropdownMenuItem(value: widget.paper!.subjectId, child: Text("${widget.paper!.subjectName} (${widget.paper!.subjectCode})", style: TextStyle(color: isDark ? Colors.white : Colors.black87)))]
                    : _subjects.map((s) => DropdownMenuItem<int>(value: s['subject_id'], child: Text("${s['name']} (${s['code']})", style: TextStyle(color: isDark ? Colors.white : Colors.black87)))).toList(),
                  onChanged: widget.paper != null ? null : (val) => setState(() => _selectedSubjectId = val),
                  validator: (val) => val == null ? "Required" : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedClassId,
                  dropdownColor: Theme.of(context).cardColor,
                  style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                  decoration: _inputDecoration("Class/Batch", Icons.people_rounded),
                  items: widget.paper != null 
                    ? [DropdownMenuItem(value: widget.paper!.classId, child: Text(widget.paper!.classId, style: TextStyle(color: isDark ? Colors.white : Colors.black87)))]
                    : _classes.map((c) => DropdownMenuItem<String>(value: c, child: Text(c, style: TextStyle(color: isDark ? Colors.white : Colors.black87)))).toList(),
                  onChanged: widget.paper != null ? null : (val) => setState(() => _selectedClassId = val),
                  validator: (val) => val == null ? "Required" : null,
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                initialValue: _title,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: _inputDecoration("Paper Title", Icons.title_rounded),
                validator: (val) => val!.isEmpty ? "Required" : null,
                onSaved: (val) => _title = val!,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _semester,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: _inputDecoration("Semester", Icons.school_rounded),
                      items: [1,2,3,4,5,6,7,8].map((s) => DropdownMenuItem(value: s, child: Text("Sem $s", style: TextStyle(color: isDark ? Colors.white : Colors.black87)))).toList(),
                      onChanged: (val) {
                        setState(() => _semester = val!);
                        _loadContext(semester: val);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _year,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: _inputDecoration("Paper Year", Icons.calendar_today_rounded),
                      items: _allowedYears.map((y) => DropdownMenuItem(value: y, child: Text("$y", style: TextStyle(color: isDark ? Colors.white : Colors.black87)))).toList(),
                      onChanged: (val) => setState(() => _year = val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _examType,
                dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: _inputDecoration("Exam Type", Icons.assignment_rounded),
                items: ['Mid-term', 'Final', 'Internal', 'Practice'].map((t) => DropdownMenuItem(value: t, child: Text(t, style: TextStyle(color: isDark ? Colors.white : Colors.black87)))).toList(),
                onChanged: (val) => setState(() => _examType = val!),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _totalMarks.toString(),
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration("Total Marks", Icons.grade_rounded),
                      onSaved: (val) => _totalMarks = int.parse(val!),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      initialValue: _durationMinutes.toString(),
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration("Duration (min)", Icons.timer_rounded),
                      onSaved: (val) => _durationMinutes = int.parse(val!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ElevatedButton(
                    onPressed: _isUploading ? null : _handleUpload,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isUploading 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : Text(widget.paper != null ? "Save Changes" : "Publish Question Paper", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileUploadZone() {
    return Column(
      children: [
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            width: double.infinity,
            height: 180,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2), width: 2, style: BorderStyle.solid),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cloud_upload_outlined, size: 48, color: Colors.indigo.withOpacity(0.5)),
                const SizedBox(height: 12),
                Text(
                  _filePath == null 
                    ? (widget.paper != null ? "Tap to replace existing file (PDF, Image)" : "Tap to select file (PDF, Image)") 
                    : basename(_filePath!),
                  style: GoogleFonts.inter(color: Theme.of(context).brightness == Brightness.dark ? Colors.blueAccent : Colors.indigo, fontWeight: FontWeight.w600),
                ),
                if (_filePath == null)
                  Text("Max size: 50MB", style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
        if (_filePath != null) ...[
          const SizedBox(height: 16),
          // AI Assist removed
        ],
      ],
    );
  }


  Widget _buildSectionTitle(String title) {
    return Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87));
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: isDark ? Colors.white24 : Colors.grey.shade400, size: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.indigo)),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E293B) : Colors.grey.shade50,
      labelStyle: TextStyle(fontSize: 14, color: isDark ? Colors.white60 : Colors.black54),
    );
  }

  String basename(String path) {
    return path.split(Platform.isWindows ? '\\' : '/').last;
  }
}
