import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/quiz_service.dart';
import '../../services/live_attendance_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UploadQuizBankScreen extends StatefulWidget {
  final int? initialSemester;
  final int? initialSubjectId;
  final String? initialClassId;

  const UploadQuizBankScreen({
    super.key, 
    this.initialSemester, 
    this.initialSubjectId, 
    this.initialClassId
  });

  @override
  State<UploadQuizBankScreen> createState() => _UploadQuizBankScreenState();
}

class _UploadQuizBankScreenState extends State<UploadQuizBankScreen> {
  final QuizService _quizService = QuizService();
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  
  int? _selectedSubjectId;
  PlatformFile? _selectedFile;
  bool _isLoading = false;
  bool _isFetchingSubjects = true;
  List<dynamic> _subjects = [];
  List<dynamic> _bankStats = [];
  bool _isFetchingStats = true;

  @override
  void initState() {
    super.initState();
    _selectedSubjectId = widget.initialSubjectId;
    _loadSubjects();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() => _isFetchingStats = true);
    final stats = await _quizService.fetchBankStatistics();
    setState(() {
      // If a subject is pre-selected, filter the stats to show ONLY that subject
      if (_selectedSubjectId != null) {
        _bankStats = stats.where((s) => s['id'] == _selectedSubjectId).toList();
      } else {
        _bankStats = stats;
      }
      _isFetchingStats = false;
    });
  }

  Future<void> _loadSubjects() async {
    final prefs = await SharedPreferences.getInstance();
    final String userIdStr = prefs.getString("studentId") ?? "0";
    final int userId = int.tryParse(userIdStr) ?? 0;

    final res = await _attendanceService.getTeacherContext(userId); 
    if (res['success'] == true) {
      setState(() {
        _subjects = res['all_subjects'] ?? [];
        _isFetchingSubjects = false;
      });
    } else {
      setState(() => _isFetchingSubjects = false);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _upload() async {
    if (_selectedSubjectId == null || _selectedFile == null) return;

    setState(() => _isLoading = true);
    final result = await _quizService.uploadBank(_selectedSubjectId!, _selectedFile!.path!);
    setState(() => _isLoading = false);

    if (result['status'] == 'success') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? "Upload Successful"),
          backgroundColor: Colors.green,
        ));
        _fetchStats(); // Refresh stats after success
        // Navigator.pop(context); // Don't pop so user can see history
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? "Upload Failed"),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Upload to Question Bank", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isFetchingSubjects 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoSection(),
                const SizedBox(height: 32),
                Text("Step 1: Select Subject", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButtonFormField<int>(
                      value: _selectedSubjectId,
                      isExpanded: true,
                      decoration: const InputDecoration(border: InputBorder.none),
                      hint: const Text("Choose Subject"),
                      items: _subjects.map((s) => DropdownMenuItem<int>(
                        value: s['id'],
                        child: Text("${s['name']} (${s['code']})"),
                      )).toList(),
                      onChanged: (val) => setState(() => _selectedSubjectId = val),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text("Step 2: Pick CSV File", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                _buildFilePicker(),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: (_selectedSubjectId == null || _selectedFile == null || _isLoading) ? null : _upload,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5A7BFF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Perform Auto-Upload", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 48),
                _buildHistorySection(),
              ],
            ),
          ),
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Bank Coverage", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18)),
            IconButton(onPressed: _fetchStats, icon: const Icon(Icons.refresh_rounded, size: 20)),
          ],
        ),
        const SizedBox(height: 16),
        _isFetchingStats 
          ? const Center(child: CircularProgressIndicator())
          : _bankStats.isEmpty
            ? _buildEmptyStats()
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _bankStats.length,
                itemBuilder: (context, index) {
                  final stat = _bankStats[index];
                  return _buildStatCard(stat);
                },
              ),
      ],
    );
  }

  Widget _buildEmptyStats() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.assignment_late_outlined, color: Colors.grey.shade300, size: 48),
          const SizedBox(height: 12),
          Text("No questions uploaded yet", style: GoogleFonts.inter(color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildStatCard(dynamic stat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(stat['name'], style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text("${stat['code']} • ${stat['total_questions']} Questions", style: GoogleFonts.inter(fontSize: 12, color: Colors.indigo.shade600, fontWeight: FontWeight.w500)),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.subject_rounded, color: Colors.indigo.shade600),
        ),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              children: [
                const Divider(),
                const SizedBox(height: 8),
                ...(stat['topics'] as List).map((topic) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(topic['name'], style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
                                Text("${topic['count']} Questions", style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500)),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _viewQuestions(stat['id'], topic['name']),
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: const Text("View All", style: TextStyle(fontSize: 12)),
                            style: TextButton.styleFrom(foregroundColor: Colors.indigo.shade600, padding: const EdgeInsets.symmetric(horizontal: 8)),
                          ),
                        ],
                      ),
                    ],
                  ),
                )).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _viewQuestions(int subjectId, String topic) async {
    showDialog(
      context: context,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final questions = await _quizService.fetchBankQuestions(subjectId, topic.trim());
      if (mounted) {
        Navigator.pop(context); // Pop loading
        _showQuestionsModal(subjectId, topic, questions);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Pop loading
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _showQuestionsModal(int subjectId, String topic, List<dynamic> questions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(topic, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18)),
                          Text("${questions.length} Questions in Bank", style: GoogleFonts.inter(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              Expanded(
                child: questions.isEmpty
                  ? const Center(child: Text("No questions found"))
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: questions.length,
                      itemBuilder: (context, index) {
                        final q = questions[index];
                        return _buildQuestionTile(q, () async {
                           // Refresh after edit/delete
                           final updated = await _quizService.fetchBankQuestions(subjectId, topic);
                           setModalState(() => questions = updated);
                           _fetchStats(); // Update main counts
                        });
                      },
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionTile(dynamic q, VoidCallback onUpdate) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(q['question_text'] ?? 'No text', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14))),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                    onPressed: () => _editBankQuestion(q, onUpdate),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () => _deleteBankQuestion(q['id'], onUpdate),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ],
          ),
          if (q['options'] != null && (q['options'] as List).isNotEmpty) ...[
            ...(q['options'] as List).asMap().entries.map((entry) {
              final idx = entry.key;
              final opt = entry.value;
              return _buildOption(opt['option_text'], q['correct_option'] == (idx + 1));
            }).toList(),
          ] else ...[
            Text("No options available", style: GoogleFonts.inter(fontSize: 12, color: Colors.red, fontStyle: FontStyle.italic)),
          ],
          if (q['explanation'] != null && q['explanation'].toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text("Exp: ${q['explanation']}", style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }

  Widget _buildOption(String? text, bool isCorrect) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(isCorrect ? Icons.check_circle : Icons.circle_outlined, size: 12, color: isCorrect ? Colors.green : Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text ?? '', style: TextStyle(fontSize: 13, color: isCorrect ? Colors.green.shade700 : Colors.black87, fontWeight: isCorrect ? FontWeight.bold : FontWeight.normal))),
        ],
      ),
    );
  }

  void _deleteBankQuestion(int id, VoidCallback onUpdate) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Question?"),
        content: const Text("This question will be permanently removed from the bank."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _quizService.deleteBankQuestion(id);
              if (success) onUpdate();
            }, 
            child: const Text("Delete", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  void _editBankQuestion(dynamic q, VoidCallback onUpdate) {
    final textController = TextEditingController(text: q['question_text'] ?? '');
    final o1 = TextEditingController(text: q['option1'] ?? '');
    final o2 = TextEditingController(text: q['option2'] ?? '');
    final o3 = TextEditingController(text: q['option3'] ?? '');
    final o4 = TextEditingController(text: q['option4'] ?? '');
    final exp = TextEditingController(text: q['explanation'] ?? '');
    int correct = int.tryParse(q['correct_option']?.toString() ?? '1') ?? 1;
    if (correct < 1 || correct > 4) correct = 1;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Edit Question"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: textController, decoration: const InputDecoration(labelText: "Question"), maxLines: 2),
                TextField(controller: o1, decoration: const InputDecoration(labelText: "Option 1")),
                TextField(controller: o2, decoration: const InputDecoration(labelText: "Option 2")),
                TextField(controller: o3, decoration: const InputDecoration(labelText: "Option 3")),
                TextField(controller: o4, decoration: const InputDecoration(labelText: "Option 4")),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: correct,
                  decoration: const InputDecoration(labelText: "Correct Option"),
                  items: [1,2,3,4].map((i) => DropdownMenuItem(value: i, child: Text("Option $i"))).toList(),
                  onChanged: (val) => setDialogState(() => correct = val!),
                ),
                TextField(controller: exp, decoration: const InputDecoration(labelText: "Explanation"), maxLines: 2),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                showDialog(context: context, builder: (context) => const Center(child: CircularProgressIndicator()));
                try {
                  final success = await _quizService.updateBankQuestion(q['id'], {
                    'question_text': textController.text,
                    'option1': o1.text,
                    'option2': o2.text,
                    'option3': o3.text,
                    'option4': o4.text,
                    'correct_option': correct,
                    'explanation': exp.text,
                  });
                  if (mounted) {
                    Navigator.pop(context); // Pop loading
                    Navigator.pop(context); // Pop edit dialog
                  }
                  if (success) {
                    onUpdate();
                  } else {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update: success=false")));
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context); // Pop loading
                    // Show full error
                    showDialog(
                      context: context, 
                      builder: (context) => AlertDialog(
                        title: const Text("Update Error"),
                        content: Text(e.toString()),
                        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
                      )
                    );
                  }
                }
              }, 
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF5A7BFF).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5A7BFF).withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF5A7BFF)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Required CSV Columns:", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF1A237E))),
                const SizedBox(height: 4),
                Text(
                  "Question, Opt1, Opt2, Opt3, Opt4, CorrectIdx(1-4), Difficulty, Topic, Explanation",
                  style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF1A237E).withOpacity(0.7)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePicker() {
    return InkWell(
      onTap: _pickFile,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _selectedFile != null ? const Color(0xFF5A7BFF) : Colors.grey.shade300, style: BorderStyle.solid),
        ),
        child: Column(
          children: [
            Icon(
              _selectedFile != null ? Icons.insert_drive_file : Icons.cloud_upload_outlined, 
              size: 56, 
              color: _selectedFile != null ? const Color(0xFF5A7BFF) : Colors.grey.shade400
            ),
            const SizedBox(height: 16),
            Text(
              _selectedFile?.name ?? "Tap to select CSV file",
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                color: _selectedFile == null ? Colors.grey : Colors.black87,
                fontWeight: _selectedFile != null ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (_selectedFile != null) ...[
              const SizedBox(height: 8),
              Text("${(_selectedFile!.size / 1024).toStringAsFixed(1)} KB", style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}
