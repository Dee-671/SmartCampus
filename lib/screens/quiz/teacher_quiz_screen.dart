import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/quiz_service.dart';
import '../../services/live_attendance_service.dart';
import '../../models/quiz_models.dart';
import 'quiz_analytics_screen.dart';
import 'create_quiz_screen.dart';
import 'upload_quiz_bank_screen.dart';

class TeacherQuizScreen extends StatefulWidget {
  const TeacherQuizScreen({super.key});

  @override
  State<TeacherQuizScreen> createState() => _TeacherQuizScreenState();
}

class _TeacherQuizScreenState extends State<TeacherQuizScreen> {
  final QuizService _quizService = QuizService();
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  bool _isLoading = true;
  List<Quiz> _quizzes = [];
  List<dynamic> _assignments = [];
  List<String> _systemClasses = [];
  List<dynamic> _systemSubjects = [];
  bool _allowAutoGenerate = true;
  int _totalAttempts = 0;
  double _avgScore = 0.0;

  // Filtering State
  String? _selectedClass = "All";
  int? _selectedSubjectId = -1; // -1 for "All"
  int _selectedSemester = 6;
  Map<String, int> _classCounts = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    
    // Use 'studentId' key as it maps to the numeric user_id required by the API
    final String userIdStr = prefs.getString("studentId") ?? "0";
    final int userId = int.tryParse(userIdStr) ?? 0;

    try {
      // Fetch quizzes and context in parallel for speed and reliability
      final quizFuture = _quizService.fetchQuizzes(semester: _selectedSemester).catchError((e) {
        debugPrint("❌ Quiz fetch error: $e");
        return <Quiz>[];
      });
      
      final contextFuture = _attendanceService.getTeacherContext(userId).catchError((e) {
        debugPrint("❌ Context fetch error: $e");
        return <String, dynamic>{'success': false, 'message': e.toString()};
      });

      final results = await Future.wait([quizFuture, contextFuture]);

      final List<Quiz> quizzes = results[0] as List<Quiz>;
      final Map<String, dynamic> contextRes = results[1] as Map<String, dynamic>;
      
      debugPrint("✅ Data Loaded. Quizzes: ${quizzes.length}, Context Success: ${contextRes['success']}");
      
        if (mounted) {
          setState(() {
            _quizzes = quizzes;
            _totalAttempts = quizzes.fold(0, (sum, item) => sum + (item.attemptScore != null ? 1 : 0)); 
            
            if (contextRes['success'] == true) {
              _assignments = contextRes['data'] ?? [];
              _systemClasses = List<String>.from(contextRes['all_classes'] ?? []);
              _systemSubjects = contextRes['all_subjects'] ?? [];
              _classCounts = Map<String, int>.from(contextRes['class_counts'] ?? {});
              
              debugPrint("📊 Classes: ${_systemClasses.length}, Subjects: ${_systemSubjects.length}");
              
              // Auto-select if nothing is selected yet OR if currently selected is not in the new lists
              if (_systemClasses.isNotEmpty) {
                if (_selectedClass != null && !_systemClasses.contains(_selectedClass) && _selectedClass != "All") {
                   _selectedClass = "All";
                }
              }
              
              if (_systemSubjects.isNotEmpty) {
                final bool subjectExists = _systemSubjects.any((s) => s['id'].toString() == _selectedSubjectId.toString());
                if (_selectedSubjectId != null && !subjectExists && _selectedSubjectId != -1) {
                  _selectedSubjectId = -1; // -1 for "All"
                }
              }
            } else {
              debugPrint("⚠️ Context API returned success=false: ${contextRes['message']}");
            }
            _isLoading = false;
          });
        }
    } catch (e) {
      debugPrint("❌ Critical Error loading quiz data: $e");
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Quiz Management", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file, color: Color(0xFF5A7BFF)),
            tooltip: "Upload to Question Bank",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UploadQuizBankScreen(
                  initialSemester: _selectedSemester,
                  initialSubjectId: _selectedSubjectId == -1 ? null : _selectedSubjectId,
                  initialClassId: _selectedClass == "All" ? null : _selectedClass,
                ),
              ),
            ),
          ),
          IconButton(icon: Icon(Icons.refresh, color: isDark ? Colors.white : Colors.black87), onPressed: _loadData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCard(isDark),
                  const SizedBox(height: 24),
                  _buildFilterBar(isDark),
                  const SizedBox(height: 16),
                  _buildSettingsSection(isDark),
                  const SizedBox(height: 24),
                  _buildQuizSection("Active Quizzes", _getFilteredQuizzes(active: true), isDark),
                  const SizedBox(height: 24),
                  _buildQuizSection("Quiz History", _getFilteredQuizzes(active: false), isDark),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(bool isDark) {
    final filteredAll = _getFilteredQuizzes(active: true) + _getFilteredQuizzes(active: false);
    final activeCount = _getFilteredQuizzes(active: true).length;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF5A7BFF), Color(0xFF8A93FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFF5A7BFF).withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Monthly Overview", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text("${_getMonthName(DateTime.now().month)} ${DateTime.now().year}", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetric("Active", "$activeCount"),
              _buildMetric("Quizzes", "${filteredAll.length}"),
              _buildMetric("Students", "${_selectedClass != null ? (_classCounts[_selectedClass] ?? 0) : _assignments.length}"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ],
    );
  }

  Widget _buildFilterBar(bool isDark) {
    return Row(
      children: [
        // Semester Filter
        Expanded(
          flex: 2,
          child: _buildFilterDropdown<int>(
            value: _selectedSemester,
            items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => 
              DropdownMenuItem(value: s, child: Text("Sem $s", style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87)))
            ).toList(),
            hint: "Sem",
            isDark: isDark,
            onChanged: (val) {
              setState(() {
                _selectedSemester = val!;
                _selectedClass = "All";
                _selectedSubjectId = -1;
              });
              _loadData();
            },
          ),
        ),
        const SizedBox(width: 8),
        // Class Filter
        Expanded(
          flex: 3,
          child: _buildFilterDropdown<String>(
            value: _selectedClass,
            items: [
              DropdownMenuItem(value: "All", child: Text("All Classes", style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87))),
              ..._systemClasses.map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87)))),
            ],
            hint: "Class",
            isDark: isDark,
            onChanged: (val) => setState(() => _selectedClass = val),
          ),
        ),
        const SizedBox(width: 8),
        // Subject Filter
        Expanded(
          flex: 4,
          child: _buildFilterDropdown<int>(
            value: _selectedSubjectId,
            items: [
              DropdownMenuItem(value: -1, child: Text("All Subjects", style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87))),
              ..._systemSubjects.map((s) {
                final id = int.tryParse(s['id'].toString()) ?? 0;
                return DropdownMenuItem<int>(
                  value: id, 
                  child: Text(s['name'], style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87), overflow: TextOverflow.ellipsis)
                );
              }),
            ],
            hint: "Subject",
            isDark: isDark,
            onChanged: (val) => setState(() => _selectedSubjectId = val),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown<T>({T? value, required List<DropdownMenuItem<T>> items, required String hint, required bool isDark, required Function(T?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          hint: Text(hint, style: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.black38)),
          isExpanded: true,
          dropdownColor: Theme.of(context).cardColor,
          onChanged: onChanged,
        ),
      ),
    );
  }

  List<Quiz> _getFilteredQuizzes({required bool active}) {
    final filtered = _quizzes.where((q) {
      final matchesClass = _selectedClass == null || _selectedClass == "All" || q.classId.trim().toLowerCase() == _selectedClass!.trim().toLowerCase();
      final matchesSubject = _selectedSubjectId == null || _selectedSubjectId == -1 || q.subjectId.toString() == _selectedSubjectId.toString();
      final matchesSemester = q.semester == _selectedSemester;
      
      final isNowActive = q.endTime.isAfter(DateTime.now());
      return matchesClass && matchesSubject && matchesSemester && (active ? isNowActive : !isNowActive);
    }).toList();
    return filtered;
  }

  Widget _buildQuizSection(String title, List<Quiz> quizzes, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            if (title == "Active Quizzes")
              ElevatedButton.icon(
                onPressed: _showCreateQuizDialog,
                icon: const Icon(Icons.add, size: 18, color: Colors.white),
                label: const Text("New Quiz", style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A7BFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (quizzes.isEmpty)
          _buildEmptySection(title == "Active Quizzes", isDark)
        else
          ...quizzes.map((q) => _buildQuizTile(q, isDark)),
      ],
    );
  }

  Widget _buildEmptySection(bool isActive, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100, style: BorderStyle.solid),
      ),
      child: Column(
        children: [
          Icon(isActive ? Icons.quiz_outlined : Icons.history_outlined, size: 32, color: isDark ? Colors.white12 : Colors.grey.shade300),
          const SizedBox(height: 8),
          Text(isActive ? "No active quizzes" : "No quiz history", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.orange),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Auto-Generation Fallback", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black87)),
                Text("System will auto-create if you don't.", style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          Switch(
            value: _allowAutoGenerate,
            onChanged: (val) {
              setState(() => _allowAutoGenerate = val);
            },
            activeColor: const Color(0xFF5A7BFF),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizTile(Quiz quiz, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade100)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: quiz.isSystemGenerated ? Colors.purple.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
              child: Icon(quiz.isSystemGenerated ? Icons.smart_toy_outlined : Icons.person, color: quiz.isSystemGenerated ? Colors.purple : Colors.blue, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: InkWell(
                onTap: () => _showAnalytics(quiz),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quiz.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 4),
                    Text(
                      "${quiz.subject} • ${quiz.classId}", 
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                      child: Text("${quiz.questionCount} Qs", style: TextStyle(color: isDark ? Colors.indigo.shade300 : Colors.indigo.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.remove_red_eye_outlined, size: 20, color: Colors.teal),
              onPressed: () => _showPreview(quiz),
              tooltip: "Preview Questions",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.blueGrey),
              onPressed: () => _editQuiz(quiz),
              tooltip: "Edit Settings",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
              onPressed: () => _confirmDelete(quiz),
              tooltip: "Delete Quiz",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            if (quiz.endTime.isAfter(DateTime.now())) ...[
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.stop_circle_outlined, size: 20, color: Colors.orange),
                onPressed: () => _confirmEndQuiz(quiz),
                tooltip: "End Quiz Now",
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.bar_chart_rounded, size: 20, color: Color(0xFF5A7BFF)),
              onPressed: () => _showAnalytics(quiz),
              tooltip: "Real-time Analytics",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(Quiz quiz) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Quiz?"),
        content: Text("Are you sure you want to remove '${quiz.title}'? This will also delete all student attempts."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _quizService.deleteQuiz(quiz.id);
              if (success) {
                _loadData();
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to delete quiz")));
                }
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _confirmEndQuiz(Quiz quiz) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("End Quiz Early?"),
        content: Text("Are you sure you want to end '${quiz.title}' right now? It will move to Quiz History and students will no longer be able to attempt it."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _quizService.updateQuiz(quiz.id, {
                'end_time': DateTime.now().subtract(const Duration(minutes: 1)).toIso8601String(),
              });
              if (success) {
                _loadData();
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to end quiz")));
                }
              }
            },
            child: const Text("End Now", style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  void _editQuiz(Quiz quiz) {
    final titleController = TextEditingController(text: quiz.title);
    final durationController = TextEditingController(text: quiz.durationMinutes.toString());
    String editClass = quiz.classId;
    int? editSubjectId = quiz.subjectId;
    int editDuration = quiz.durationMinutes;
    int editSemester = quiz.semester;
    DateTime editStart = quiz.startTime;
    DateTime editEnd = quiz.endTime;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Edit Quiz Settings"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: "Title"),
                  controller: titleController,
                ),
                TextField(
                  decoration: const InputDecoration(labelText: "Duration (mins)"),
                  keyboardType: TextInputType.number,
                  controller: durationController,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _systemSubjects.any((s) => int.tryParse(s['id'].toString()) == editSubjectId) ? editSubjectId : null,
                  decoration: const InputDecoration(labelText: "Subject"),
                  items: () {
                    final Map<int, dynamic> uniqueMap = {};
                    for (var s in _systemSubjects) {
                      final id = int.tryParse(s['id'].toString());
                      if (id != null && !uniqueMap.containsKey(id)) uniqueMap[id] = s;
                    }
                    return uniqueMap.values.map((s) {
                      final id = int.tryParse(s['id'].toString()) ?? 0;
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(s['name']),
                      );
                    }).toList();
                  }(),
                  onChanged: (val) => setDialogState(() => editSubjectId = val),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _systemClasses.contains(editClass) ? editClass : null,
                  decoration: const InputDecoration(labelText: "Class"),
                  items: _systemClasses.map((c) => DropdownMenuItem<String>(
                    value: c,
                    child: Text(c),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => editClass = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: [1, 2, 3, 4, 5, 6, 7, 8].contains(editSemester) ? editSemester : 1,
                  decoration: const InputDecoration(labelText: "Semester"),
                  items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem<int>(
                    value: s,
                    child: Text("Semester $s"),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => editSemester = val!),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Start Time", style: TextStyle(fontSize: 14)),
                  subtitle: Text("${editStart.day}/${editStart.month} ${editStart.hour}:${editStart.minute.toString().padLeft(2, '0')}"),
                  trailing: const Icon(Icons.calendar_month, size: 20),
                  onTap: () async {
                    final date = await showDatePicker(context: context, initialDate: editStart, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (date != null && context.mounted) {
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(editStart));
                      if (time != null) {
                        setDialogState(() => editStart = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                      }
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("End Time", style: TextStyle(fontSize: 14)),
                  subtitle: Text("${editEnd.day}/${editEnd.month} ${editEnd.hour}:${editEnd.minute.toString().padLeft(2, '0')}"),
                  trailing: const Icon(Icons.calendar_month, size: 20),
                  onTap: () async {
                    final date = await showDatePicker(context: context, initialDate: editEnd, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (date != null && context.mounted) {
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(editEnd));
                      if (time != null) {
                        setDialogState(() => editEnd = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                final success = await _quizService.updateQuiz(quiz.id, {
                  'title': titleController.text,
                  'duration_minutes': int.tryParse(durationController.text) ?? editDuration,
                  'subject_id': editSubjectId,
                  'class_id': editClass,
                  'semester': editSemester,
                  'start_time': editStart.toIso8601String(),
                  'end_time': editEnd.toIso8601String(),
                });
                if (context.mounted) Navigator.pop(context);
                if (success) _loadData();
              },
              child: const Text("Save Changes"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.quiz_outlined, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("No quizzes created yet.", style: TextStyle(color: Colors.grey.shade500)),
          const SizedBox(height: 8),
          TextButton(onPressed: _showCreateQuizDialog, child: const Text("Create the first one")),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    return months[month - 1];
  }

  void _showPreview(Quiz quiz) async {
    showDialog(
      context: context,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final details = await _quizService.fetchQuizDetails(quiz.id);
      final questions = (details['questions'] as List).map((q) => QuizQuestion.fromJson(q)).toList();
      
      if (mounted) {
        Navigator.pop(context); // Pop loading
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text("Preview: ${quiz.title}"),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
                  child: questions.isEmpty 
                    ? const Center(child: Text("No questions found in this quiz."))
                    : ListView.builder(
                        itemCount: questions.length,
                        itemBuilder: (context, i) {
                          final q = questions[i];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text("Q${i+1}:", style: const TextStyle(fontWeight: FontWeight.bold)),
                                        _buildDifficultyChip(q.difficulty),
                                        Text(q.text, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_note_rounded, size: 20, color: Colors.blue),
                                    onPressed: () => _editQuestion(quiz.id, q),
                                    tooltip: "Edit Question",
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (q.type == 'MCQ' && q.options != null)
                                ...q.options!.map((o) {
                                  final isCorrect = o.isCorrect;
                                  return Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(left: 16, bottom: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isCorrect ? Colors.green.withOpacity(0.1) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: isCorrect ? Border.all(color: Colors.green.withOpacity(0.3)) : null,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text("• ${o.text}", 
                                            style: TextStyle(
                                              color: isCorrect ? Colors.green.shade700 : null, 
                                              fontWeight: isCorrect ? FontWeight.bold : null
                                            )
                                          ),
                                        ),
                                        if (isCorrect) ...[
                                          const SizedBox(width: 8),
                                          const Icon(Icons.check_circle, color: Colors.green, size: 14),
                                        ],
                                      ],
                                    ),
                                  );
                                })
                              else
                                Padding(
                                  padding: const EdgeInsets.only(left: 16, bottom: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Ans: ${q.explanation ?? 'One word answer'}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                      if (q.explanation != null)
                                        Text("Explanation: ${q.explanation}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                              const Divider(),
                            ],
                          );
                        },
                      ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error loading preview: $e")));
      }
    }
  }

  Widget _buildDifficultyChip(String difficulty) {
    Color color = Colors.green;
    int marks = 1;
    final diffLower = difficulty.toLowerCase();
    if (diffLower == 'medium') {
      color = Colors.orange;
      marks = 2;
    } else if (diffLower == 'hard') {
      color = Colors.red;
      marks = 3;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        "${difficulty.toUpperCase()} • $marks ${marks == 1 ? 'Mark' : 'Marks'}",
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showAnalytics(Quiz quiz) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuizAnalyticsScreen(quiz: quiz),
      ),
    );
  }

  void _showCreateQuizDialog() {
    String? selectedClass = _selectedClass;
    int? selectedSubjectId = _selectedSubjectId;
    int selectedSemester = 6; // Default to 6 as requested
    final titleController = TextEditingController(text: "Monthly Quiz - ${DateTime.now().month}/${DateTime.now().year}");

    bool isGenerating = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Create Monthly Quiz"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: "Quiz Title", hintText: "e.g. April Monthly Quiz"),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _systemSubjects.any((s) => int.tryParse(s['id'].toString()) == selectedSubjectId) ? selectedSubjectId : null,
                  isExpanded: true,
                  hint: const Text("Select Subject"),
                  items: () {
                    final Map<int, dynamic> uniqueMap = {};
                    for (var s in _systemSubjects) {
                      final id = int.tryParse(s['id'].toString());
                      if (id != null && !uniqueMap.containsKey(id)) uniqueMap[id] = s;
                    }
                    return uniqueMap.values.map((s) {
                      final id = int.tryParse(s['id'].toString()) ?? 0;
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text("${s['name']} (${s['code']})"),
                      );
                    }).toList();
                  }(),
                  onChanged: (val) => setDialogState(() => selectedSubjectId = val),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _systemClasses.contains(selectedClass) ? selectedClass : null,
                  decoration: const InputDecoration(labelText: "Class"),
                  items: _systemClasses.map((c) => DropdownMenuItem<String>(
                    value: c,
                    child: Text(c),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedClass = val),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedSemester,
                  isExpanded: true,
                  hint: const Text("Select Semester"),
                  items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem<int>(
                    value: s,
                    child: Text("Semester $s"),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedSemester = val!),
                ),
                if (isGenerating) ...[
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text("Generating Quiz...", style: TextStyle(fontSize: 12)),
                ] else ...[
                  const SizedBox(height: 20),
                  const Text(
                    "Choose how you want to build the questions.",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
          actions: isGenerating ? [] : [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            OutlinedButton(
              onPressed: (selectedSubjectId == null || selectedClass == null) ? null : () async {
                final bool? quizCreated = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CreateQuizScreen(
                    subjectId: selectedSubjectId!,
                    classId: selectedClass!,
                    semester: selectedSemester,
                    initialTitle: titleController.text,
                  )),
                );
                if (quizCreated == true) {
                   _loadData();
                   if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text("Manual Build"),
            ),
            ElevatedButton(
              onPressed: (selectedSubjectId == null || selectedClass == null) ? null : () async {
                setDialogState(() => isGenerating = true);
                final success = await _quizService.triggerAutoGen(selectedSubjectId!, selectedClass!, semester: selectedSemester);
                if (success) {
                  _loadData();
                  if (context.mounted) Navigator.pop(context);
                } else {
                  setDialogState(() => isGenerating = false);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text("Auto-generation failed. Please upload more questions to the bank for this subject."),
                      backgroundColor: Colors.red,
                    ));
                  }
                }
              },
              child: const Text("Auto-Generate"),
            ),
          ],
        ),
      ),
    );
  }

  void _editQuestion(int quizId, QuizQuestion question) {
    final qController = TextEditingController(text: question.text);
    
    // Create controllers for options
    List<TextEditingController> optControllers = [];
    int correctIdx = -1;

    if (question.options != null) {
      for (int i = 0; i < question.options!.length; i++) {
        optControllers.add(TextEditingController(text: question.options![i].text));
        if (question.options![i].isCorrect) correctIdx = i;
      }
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Edit Question & Options"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: qController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: "Question Text", border: OutlineInputBorder()),
                ),
                const SizedBox(height: 20),
                const Text("Options (Select the correct one)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                ...List.generate(optControllers.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Radio<int>(
                          value: index,
                          groupValue: correctIdx,
                          onChanged: (val) => setDialogState(() => correctIdx = val!),
                          activeColor: Colors.green,
                        ),
                        Expanded(
                          child: TextField(
                            controller: optControllers[index],
                            decoration: InputDecoration(
                              hintText: "Option ${index + 1}",
                              isDense: true,
                              border: const OutlineInputBorder(),
                              focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.green)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                // Collect data
                List<Map<String, dynamic>> updatedOptions = [];
                for (int i = 0; i < optControllers.length; i++) {
                  updatedOptions.add({
                    'id': question.options![i].id,
                    'option_text': optControllers[i].text,
                    'is_correct': (i == correctIdx) ? 1 : 0,
                  });
                }

                final success = await _quizService.updateQuestion(question.id, {
                  'question_text': qController.text,
                  'options': updatedOptions,
                });

                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Question updated successfully!"), backgroundColor: Colors.green));
                  Navigator.pop(context);
                  // Refresh the preview
                  _showPreview(_quizzes.firstWhere((q) => q.id == quizId)); 
                } else if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Update failed. Check your connection."), backgroundColor: Colors.red));
                }
              },
              child: const Text("Save All Changes"),
            ),
          ],
        ),
      ),
    );
  }
}

