import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/smart_api_service.dart';
import '../../services/live_attendance_service.dart';

class UploadNotesScreen extends StatefulWidget {
  const UploadNotesScreen({super.key});

  @override
  _UploadNotesScreenState createState() => _UploadNotesScreenState();
}

class _UploadNotesScreenState extends State<UploadNotesScreen> {
  final SmartApiService _apiService = SmartApiService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  final TextEditingController _titleController = TextEditingController();
  
  // Selection state
  int? _selectedSubjectId;
  String? _selectedSubjectName;
  String? _selectedClass;
  int? _selectedSemester;
  
  String? _fileName;
  String? _filePath;
  bool _isUploading = false;
  bool _isLoadingContext = true;
  
  List<dynamic> _assignments = [];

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
        _isLoadingContext = false;
      });
    } else {
      setState(() => _isLoadingContext = false);
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
    );

    if (result != null) {
      setState(() {
        _fileName = result.files.single.name;
        _filePath = result.files.single.path;
      });
    }
  }

  Future<void> _handleUpload() async {
    if (_titleController.text.isEmpty || _filePath == null || _selectedSubjectId == null || _selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields and select a file"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isUploading = true);
    
    try {
      final response = await _apiService.uploadNoteWithResponse(
        title: _titleController.text,
        filePath: _filePath!,
        subjectId: _selectedSubjectId!.toString(),
        classId: _selectedClass!,
        semester: _selectedSemester,
      );

      final decoded = json.decode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300 && decoded['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Notes for $_selectedSubjectName ($_selectedClass) uploaded successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      } else {
        final errorMsg = decoded['message'] ?? "Upload failed";
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
        );
      }
    } catch(e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Upload Notes", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFormHeader(),
            const SizedBox(height: 32),
            _buildInputField("Note Title", "e.g., Week 1 - Architecture Overview", _titleController),
            const SizedBox(height: 24),
            _buildSubjectDropdown(),
            const SizedBox(height: 24),
            _buildClassDropdown(),
            const SizedBox(height: 24),
            _buildSemesterDropdown(),
            const SizedBox(height: 24),
            _buildFilePicker(),
            const SizedBox(height: 48),
            _buildUploadButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildFormHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Share Knowledge",
          style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
        ),
        const SizedBox(height: 8),
        Text(
          "Upload PDF or text notes to your class",
          style: GoogleFonts.inter(fontSize: 14, color: isDark ? Colors.white60 : Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildInputField(String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white24 : Colors.grey.shade400),
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.indigo, width: 2)),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Subject",
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedSubjectId,
              isExpanded: true,
              dropdownColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
              hint: Text("Select Subject", style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87)),
              onChanged: (val) {
                final assignment = _assignments.firstWhere((a) => int.tryParse(a['subject_id'].toString()) == val);
                setState(() {
                  _selectedSubjectId = val;
                  _selectedSubjectName = assignment['name'];
                  // Auto-select class if only one available for this subject
                  final classes = _assignments.where((a) => int.tryParse(a['subject_id'].toString()) == val).map((a) => a['class_id']).toSet().toList();
                  if (classes.length == 1) _selectedClass = classes[0];
                });
              },
              items: () {
                final Map<int, dynamic> uniqueMap = {};
                for (var a in _assignments) {
                  final id = int.tryParse(a['subject_id'].toString());
                  if (id != null && !uniqueMap.containsKey(id)) uniqueMap[id] = a;
                }
                return uniqueMap.values.map((a) {
                  final id = int.tryParse(a['subject_id'].toString()) ?? 0;
                  return DropdownMenuItem<int>(
                    value: id, 
                    child: Text(a['name'], style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87))
                  );
                }).toList();
              }(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClassDropdown() {
    final availableClasses = _selectedSubjectId == null 
      ? <String>[] 
      : _assignments.where((a) => a['subject_id'] == _selectedSubjectId).map((a) => a['class_id'].toString()).toSet().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Target Class",
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: _selectedSubjectId == null 
                ? (Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100) 
                : (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedClass,
              isExpanded: true,
              hint: Text(_selectedSubjectId == null ? "Select Subject First" : "Select Class"),
              onChanged: _selectedSubjectId == null ? null : (val) => setState(() => _selectedClass = val),
              items: availableClasses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSemesterDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Semester (Optional)",
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedSemester,
              isExpanded: true,
              hint: const Text("Select Semester"),
              onChanged: (val) => setState(() => _selectedSemester = val),
              items: [
                ...[1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Semester $s"))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Select Document",
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade700),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.02),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.indigo.withOpacity(0.2), style: BorderStyle.solid),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_upload_outlined, size: 48, color: Colors.indigo.shade300),
                const SizedBox(height: 16),
                Text(
                  _fileName ?? "Choose a file to upload",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: _fileName != null ? FontWeight.bold : FontWeight.normal,
                    color: _fileName != null ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87) : Colors.grey.shade500,
                  ),
                ),
                if (_fileName == null) ...[
                  const SizedBox(height: 4),
                  Text("Supported: PDF, DOC, TXT (Max 10MB)", style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isUploading ? null : _handleUpload,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.indigo,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isUploading 
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(
              "Start Upload",
              style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
      ),
    );
  }
}
