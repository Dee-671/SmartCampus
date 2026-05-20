import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/quiz_service.dart';
import '../../models/quiz_models.dart';
import 'quiz_attempt_screen.dart';
import 'quiz_result_screen.dart';
import 'quiz_view_details_screen.dart';

class StudentQuizListScreen extends StatefulWidget {
  const StudentQuizListScreen({super.key});

  @override
  State<StudentQuizListScreen> createState() => _StudentQuizListScreenState();
}

class _StudentQuizListScreenState extends State<StudentQuizListScreen> {
  final QuizService _quizService = QuizService();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _historyKey = GlobalKey();
  final GlobalKey _activeKey = GlobalKey();

  bool _isLoading = true;
  List<Quiz> _activeQuizzes = [];
  List<QuizHistoryItem> _history = [];
  int _selectedSemester = 1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadInitialSemester().then((_) => _loadData());
  }

  Future<void> _loadInitialSemester() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final semester = prefs.getInt("userSemester") ?? 1;
      setState(() {
        _selectedSemester = semester;
      });
    } catch (e) {
      debugPrint("Error loading initial semester: $e");
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final active = await _quizService.fetchQuizzes(semester: _selectedSemester);
      final history = await _quizService.fetchHistory(semester: _selectedSemester);
      setState(() {
        _activeQuizzes = active;
        _history = history;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Remove duplicates by ID and sort by created_at DESC
    final Map<int, Quiz> uniqueQuizzes = {};
    for (var q in _activeQuizzes) {
      uniqueQuizzes[q.id] = q;
    }
    final sortedQuizzes = uniqueQuizzes.values.toList()
      ..sort((a, b) => b.id.compareTo(a.id)); // Using ID as proxy for created_at if timestamp missing in model

    final teacherQuizzes = sortedQuizzes.where((q) => q.createdBy == 'teacher').toList();
    final systemQuizzes = sortedQuizzes.where((q) => q.createdBy == 'system').toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Monthly Quizzes", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.white)),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSemesterSelector(isDark),
                    const SizedBox(height: 16),
                    _buildQuickSummary(),
                    const SizedBox(height: 24),

                    if (teacherQuizzes.isNotEmpty || systemQuizzes.isNotEmpty)
                      SizedBox(key: _activeKey),

                    if (teacherQuizzes.isNotEmpty) ...[
                      _buildSectionHeader("Teacher Assigned", Icons.person_pin_rounded, Colors.blue),
                      const SizedBox(height: 12),
                      ...teacherQuizzes.map((q) => _buildQuizCard(q)),
                      const SizedBox(height: 24),
                    ],
                    
                    if (systemQuizzes.isNotEmpty) ...[
                      _buildSectionHeader("System Generated", Icons.auto_awesome, Colors.purple),
                      const SizedBox(height: 12),
                      ...systemQuizzes.map((q) => _buildQuizCard(q)),
                      const SizedBox(height: 24),
                    ],

                    if (_activeQuizzes.isEmpty)
                      _buildEmptyState("No active quizzes for your class right now."),
                    
                    if (_history.isNotEmpty) ...[
                      const Divider(height: 48),
                      _buildSectionHeader("Stored Records & History", Icons.history, Colors.grey, key: _historyKey),
                      const SizedBox(height: 12),
                      ..._history.map((h) => _buildHistoryCard(h)),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color, {Key? key}) {
    return Row(
      key: key,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(title.toUpperCase(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: color)),
      ],
    );
  }

  Widget _buildQuickSummary() {
    final int submitted = _history.length;
    final int pending = _activeQuizzes.where((q) => q.attemptStatus == 'In-Progress' || q.attemptStatus == 'Started').length;
    final int notDone = _activeQuizzes.where((q) => q.attemptStatus == null || q.attemptStatus == 'Not Started').length;

    return Row(
      children: [
        Expanded(child: _buildSummaryCard("Submitted", submitted.toString(), Icons.check_circle_outline, Colors.green, _scrollToHistory)),
        const SizedBox(width: 12),
        Expanded(child: _buildSummaryCard("Pending", pending.toString(), Icons.pending_outlined, Colors.orange, _scrollToActive)),
        const SizedBox(width: 12),
        Expanded(child: _buildSummaryCard("Not Done", notDone.toString(), Icons.quiz_outlined, Colors.blue, _scrollToActive)),
      ],
    );
  }

  Widget _buildSummaryCard(String label, String value, IconData icon, Color color, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? color.withOpacity(0.1) : color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color.withOpacity(0.8), letterSpacing: 0.5)),
          ],
        ),
      ),
    );
  }

  void _scrollToHistory() {
    if (_historyKey.currentContext != null) {
      Scrollable.ensureVisible(_historyKey.currentContext!, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  void _scrollToActive() {
    if (_activeKey.currentContext != null) {
      Scrollable.ensureVisible(_activeKey.currentContext!, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  Widget _buildEmptyState(String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Icon(Icons.quiz_outlined, size: 48, color: isDark ? Colors.white12 : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade500, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildQuizCard(Quiz quiz) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isCompleted = quiz.attemptStatus == 'Submitted';
    final bool isInProgress = quiz.attemptStatus == 'In-Progress' || quiz.attemptStatus == 'Started';
    final bool isExpired = quiz.endTime.isBefore(DateTime.now());
    final bool isActive = quiz.status == 'active' && !isExpired;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      color: Theme.of(context).cardColor,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
        ),
        child: InkWell(
          onTap: () => _handleQuizTap(quiz),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildStatusIndicator(isCompleted, isInProgress, isActive, isDark),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(quiz.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : const Color(0xFF1A1C1E)))),
                          if (isExpired) 
                            _buildBadge("EXPIRED", Colors.red)
                          else if (quiz.status == 'draft')
                            _buildBadge("DRAFT", Colors.orange)
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.subject, size: 12, color: isDark ? Colors.white38 : Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(quiz.subject, style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 12)),
                          const SizedBox(width: 12),
                          Icon(Icons.help_outline, size: 12, color: isDark ? Colors.white38 : Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text("${quiz.questionCount} Qs", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isCompleted)
                  _buildResultsBadge(quiz)
                else
                  Icon(Icons.arrow_forward_ios, size: 14, color: isDark ? Colors.white12 : Colors.grey.shade300),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(bool isCompleted, bool isInProgress, bool isActive, bool isDark) {
    Color color = isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade200;
    IconData icon = Icons.lock_outline;

    if (isCompleted) {
      color = isDark ? Colors.green.withOpacity(0.15) : Colors.green.shade50;
      icon = Icons.check_circle_outline;
    } else if (isInProgress) {
      color = isDark ? Colors.orange.withOpacity(0.15) : Colors.orange.shade50;
      icon = Icons.pending_outlined;
    } else if (isActive) {
      color = isDark ? Theme.of(context).colorScheme.primary.withOpacity(0.15) : Colors.blue.shade50;
      icon = Icons.play_arrow_outlined;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Icon(icon, color: _getColor(isCompleted, isInProgress, isActive), size: 24),
    );
  }

  Color _getColor(bool c, bool p, bool a) {
    if (c) return Colors.green;
    if (p) return Colors.orange;
    if (a) return Colors.blue;
    return Colors.grey;
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildResultsBadge(Quiz quiz) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text("${quiz.attemptScore?.toInt() ?? 0}/${quiz.maxMarks}", 
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
        const Text("SCORE", style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
      ],
    );
  }

  Widget _buildHistoryCard(QuizHistoryItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade100),
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => QuizViewDetailsScreen(quizId: item.id, title: item.title),
            ),
          );
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isDark ? Colors.blue.withOpacity(0.15) : Colors.blue.shade50,
          child: const Icon(Icons.assignment_turned_in, color: Colors.blue, size: 20),
        ),
        title: Text(item.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)),
        subtitle: Text("${item.subject} • Submitted", style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey.shade500)),
        trailing: Text("${item.score.toInt()}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
      ),
    );
  }

  Widget _buildSemesterSelector(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_view_day, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text("Semester:", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
          const Spacer(),
          DropdownButton<int>(
            value: _selectedSemester,
            underline: const SizedBox(),
            items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(
              value: s,
              child: Text("Semester $s", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            )).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedSemester = val;
                  _loadData();
                });
              }
            },
          ),
        ],
      ),
    );
  }

  void _handleQuizTap(Quiz quiz) async {
    if (quiz.attemptStatus == 'Submitted') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QuizViewDetailsScreen(quizId: quiz.id, title: quiz.title),
        ),
      );
      return;
    }

    if (quiz.status != 'active') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("This quiz is currently inactive.")));
      return;
    }

    if (quiz.endTime.isBefore(DateTime.now())) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QuizViewDetailsScreen(quizId: quiz.id, title: quiz.title),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Ready to start?"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Quiz: ${quiz.title}",
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.timer_outlined, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Text("Duration: ${quiz.durationMinutes} minutes"),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.assignment_outlined, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Text("Total Marks: ${quiz.maxMarks}"),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.2)),
              ),
              child: const Text(
                "Once started, your progress will be tracked. Do not close the app.",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              "LATER",
              style: TextStyle(
                color: Color(0xFF5A7BFF),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5A7BFF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text("START NOW", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final result = await _quizService.startAttempt(quiz.id);
      
      if (!mounted) return;
      Navigator.pop(context); // Close loading

      if (result['success'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => QuizAttemptScreen(quiz: quiz, attemptId: result['attempt_id']),
          ),
        ).then((_) => _loadData());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message']),
          backgroundColor: Colors.red,
        ));
      }
    }
  }
}
