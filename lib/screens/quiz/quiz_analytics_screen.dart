import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/quiz_service.dart';
import '../../models/quiz_models.dart';

class QuizAnalyticsScreen extends StatefulWidget {
  final Quiz quiz;

  const QuizAnalyticsScreen({super.key, required this.quiz});

  @override
  State<QuizAnalyticsScreen> createState() => _QuizAnalyticsScreenState();
}

class _QuizAnalyticsScreenState extends State<QuizAnalyticsScreen> {
  final QuizService _quizService = QuizService();
  bool _isLoading = true;
  List<dynamic> _students = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final res = await _quizService.fetchAnalytics(widget.quiz.id);
      if (mounted) {
        setState(() {
          _students = res['students'] ?? [];
          _summary = res['summary'] ?? {};
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Quiz Analytics", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchData),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderInfo(),
                  const SizedBox(height: 24),
                  _buildStatsGrid(),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Student List", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(20)),
                        child: Text("${_students.length} Total", style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildStudentList(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.quiz.title, style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
        const SizedBox(height: 4),
        Text("${widget.quiz.subject} • ${widget.quiz.classId}", style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard("Completed", "${_summary['completed'] ?? 0}", Icons.check_circle_outline, Colors.green),
        _buildStatCard("In Progress", "${_summary['in_progress'] ?? 0}", Icons.pending_outlined, Colors.orange),
        _buildStatCard("Not Started", "${_summary['not_started'] ?? 0}", Icons.not_interested, Colors.red),
        _buildStatCard("Avg. Score", "${_summary['avg_score'] ?? 0}/${_summary['max_marks'] ?? 0}", Icons.analytics_outlined, Colors.blue),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudentList() {
    if (_students.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text("No students found in this class.", style: TextStyle(color: Colors.grey.shade500)),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _students.length,
      itemBuilder: (context, index) {
        final s = _students[index];
        final status = s['status'] ?? 'Not Started';
        final score = s['score'];
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(16), 
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]
          ),
          child: InkWell(
            onTap: status == 'Submitted' ? () => _showAttemptDetails(s['student_id'], s['student_name']) : null,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _getStatusColor(status).withOpacity(0.1),
                    child: Text(s['student_name'][0], style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['student_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(s['student_id'], style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (status == 'Submitted')
                        Row(
                          children: [
                            Text("${score ?? 0}/${_summary['max_marks'] ?? 0}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, size: 16, color: Colors.blue),
                          ],
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: _getStatusColor(status).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                          child: Text(status, style: TextStyle(color: _getStatusColor(status), fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      if (s['submit_time'] != null)
                        Text(_formatDate(s['submit_time']), style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAttemptDetails(String studentId, String studentName) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AttemptDetailsSheet(
        studentId: studentId,
        studentName: studentName,
        quizId: widget.quiz.id,
        quizService: _quizService,
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Submitted': return Colors.green;
      case 'In-Progress': 
      case 'Started': 
        return Colors.orange;
      default: return Colors.red;
    }
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      return "${dt.day}/${dt.month} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return dateStr;
    }
  }
}

class _AttemptDetailsSheet extends StatefulWidget {
  final String studentId;
  final String studentName;
  final int quizId;
  final QuizService quizService;

  const _AttemptDetailsSheet({
    required this.studentId,
    required this.studentName,
    required this.quizId,
    required this.quizService,
  });

  @override
  State<_AttemptDetailsSheet> createState() => _AttemptDetailsSheetState();
}

class _AttemptDetailsSheetState extends State<_AttemptDetailsSheet> {
  bool _isLoading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final res = await widget.quizService.fetchAttemptDetails(widget.studentId, widget.quizId);
    if (mounted) {
      setState(() {
        _data = res;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          _buildDragHandle(),
          _buildHeader(),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _data == null || _data!['questions'] == null || (_data!['questions'] as List).isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.info_outline, size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text("No questions or details found for this attempt.", style: TextStyle(color: Colors.grey)),
                            TextButton(onPressed: _loadDetails, child: const Text("Retry")),
                          ],
                        ),
                      )
                    : _buildQuestionsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDragHandle() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      width: 40,
      height: 4,
      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
    );
  }

  Widget _buildHeader() {
    final rawScore = _data?['attempt']?['score'];
    final parsedScore = double.tryParse(rawScore?.toString() ?? '');
    final scoreDisplay = parsedScore != null
        ? (parsedScore % 1 == 0 ? parsedScore.toInt().toString() : parsedScore.toString())
        : (rawScore?.toString() ?? '0');
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.studentName, style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold)),
                Text("ID: ${widget.studentId}", style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
              ],
            ),
          ),
          if (!_isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  Text("Score", style: TextStyle(color: Colors.blue.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
                  Text(scoreDisplay, style: GoogleFonts.inter(color: Colors.blue.shade700, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuestionsList() {
    final List<dynamic> questions = _data!['questions'];
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final q = questions[index];
        final isCorrectStr = q['is_correct']?.toString();
        final isCorrect = isCorrectStr == '1' || isCorrectStr == 'true' || q['is_correct'] == true;
        final type = q['question_type'];
        
        return Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text("${index + 1}", 
                        style: TextStyle(color: isCorrect ? Colors.green : Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "QUESTION ${index + 1}",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const Spacer(),
                  _buildDifficultyBadge(q['difficulty'] ?? 'Easy'),
                ],
              ),
              const SizedBox(height: 12),
              Text(q['question_text'], 
                style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
              const SizedBox(height: 16),
              if (type == 'MCQ') _buildMcqOptions(q) else _buildTextAnswer(q),
              if (q['explanation'] != null && q['explanation'].toString().isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.blue.shade50.withOpacity(0.5), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 16, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(child: Text(q['explanation'], style: TextStyle(fontSize: 12, color: Colors.blue.shade800))),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMcqOptions(Map<String, dynamic> q) {
    final List<dynamic> options = q['options'] ?? [];
    final selectedId = q['selected_option_id']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...options.map((opt) {
          final optId = opt['id']?.toString();
          final isSelected = optId == selectedId;
          final isCorrect = opt['is_correct']?.toString() == '1' || 
                            opt['is_correct'] == true || 
                            opt['is_correct']?.toString() == 'true';
          
          Color bgColor = Colors.grey.shade50;
          Color borderColor = Colors.grey.shade200;
          IconData icon = Icons.radio_button_off;
          Color iconColor = Colors.grey.shade400;

          if (isSelected && isCorrect) {
            bgColor = Colors.green.shade50;
            borderColor = Colors.green.shade300;
            icon = Icons.check_circle;
            iconColor = Colors.green;
          } else if (isSelected && !isCorrect) {
            bgColor = Colors.red.shade50;
            borderColor = Colors.red.shade300;
            icon = Icons.cancel;
            iconColor = Colors.red;
          } else if (isCorrect) {
            borderColor = Colors.green.shade300;
            icon = Icons.check_circle_outline;
            iconColor = Colors.green.withOpacity(0.7);
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    opt['option_text'] ?? '',
                    style: TextStyle(
                      fontSize: 14, 
                      color: Colors.black87,
                      fontWeight: isSelected || isCorrect ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
        if (selectedId == null || selectedId == '0' || selectedId == '')
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              "Skipped / Not Answered",
              style: TextStyle(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }

  Widget _buildTextAnswer(Map<String, dynamic> q) {
    final studentAns = q['text_answer'] ?? 'No answer provided';
    final correctAns = q['correct_answer'];
    final isCorrectStr = q['is_correct']?.toString();
    final isCorrect = isCorrectStr == '1' || isCorrectStr == 'true' || q['is_correct'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Student's Answer:", style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isCorrect ? Colors.green.shade200 : Colors.red.shade200),
          ),
          child: Text(studentAns, style: TextStyle(fontWeight: FontWeight.bold, color: isCorrect ? Colors.green.shade900 : Colors.red.shade900)),
        ),
        if (!isCorrect) ...[
          const SizedBox(height: 12),
          Text("Correct Answer:", style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          const SizedBox(height: 4),
          Text(correctAns ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
        ]
      ],
    );
  }

  Widget _buildDifficultyBadge(String difficulty) {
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        "${difficulty.toUpperCase()} • $marks ${marks == 1 ? 'Mark' : 'Marks'}",
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
