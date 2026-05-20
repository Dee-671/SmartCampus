import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/quiz_service.dart';
import '../../models/quiz_models.dart';

class QuizViewDetailsScreen extends StatefulWidget {
  final int quizId;
  final String title;

  const QuizViewDetailsScreen({
    super.key, 
    required this.quizId, 
    required this.title
  });

  @override
  State<QuizViewDetailsScreen> createState() => _QuizViewDetailsScreenState();
}

class _QuizViewDetailsScreenState extends State<QuizViewDetailsScreen> {
  final QuizService _quizService = QuizService();
  bool _isLoading = true;
  List<QuizQuestion> _questions = [];
  String? _error;
  double? _score;
  DateTime? _submitTime;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final studentId = prefs.getString("studentRecordId") ?? "";
      
      // Attempt to fetch detailed attempt first
      final data = await _quizService.fetchAttemptDetails(studentId, widget.quizId);
      
      if (data != null && data['questions'] != null) {
        setState(() {
          _questions = (data['questions'] as List)
              .map((q) => QuizQuestion.fromJson(q))
              .toList();
          final attempt = data['attempt'];
          if (attempt != null) {
            _score = double.tryParse(attempt['score']?.toString() ?? '');
            _submitTime = DateTime.tryParse(attempt['submit_time']?.toString() ?? '');
          }
          _isLoading = false;
        });
      } else {
        // Fallback to basic details if no attempt found
        final basicData = await _quizService.fetchQuizDetails(widget.quizId);
        if (basicData['questions'] != null) {
          setState(() {
            _questions = (basicData['questions'] as List)
                .map((q) => QuizQuestion.fromJson(q))
                .toList();
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = "No questions found for this quiz.";
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        _error = "Failed to load questions: $e";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _questions.isEmpty
                  ? _buildEmptyState()
                  : _buildQuestionsList(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          TextButton(onPressed: _loadQuestions, child: const Text("Retry")),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text("No questions available for this quiz.", style: TextStyle(color: Colors.grey)),
    );
  }

  Widget _buildQuestionsList() {
    // Count stats
    int correctCount = 0;
    int incorrectCount = 0;
    int skippedCount = 0;
    for (var q in _questions) {
      if (q.type == 'MCQ') {
        final isNotAnswered = q.selectedOptionId == null || q.selectedOptionId == 0 || q.selectedOptionId == -1;
        if (isNotAnswered) {
          skippedCount++;
        } else {
          final selectedOpt = q.options?.firstWhere(
            (opt) => opt.id == q.selectedOptionId,
            orElse: () => QuizOption(id: -1, text: '', isCorrect: false),
          );
          if (selectedOpt != null && selectedOpt.isCorrect) {
            correctCount++;
          } else {
            incorrectCount++;
          }
        }
      } else {
        if (q.textAnswer == null || q.textAnswer!.trim().isEmpty) {
          skippedCount++;
        } else if (q.isCorrect == true) {
          correctCount++;
        } else {
          incorrectCount++;
        }
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _questions.length + (_score != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (_score != null && index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "QUIZ RESULT",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    if (_submitTime != null)
                      Text(
                        "${_submitTime!.day}/${_submitTime!.month}/${_submitTime!.year}",
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _score! % 1 == 0 ? _score!.toInt().toString() : _score!.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      "Scored Marks",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: Colors.white24, height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildScoreStatItem(Icons.check_circle_outline, "$correctCount Correct", Colors.green.shade100),
                    _buildScoreStatItem(Icons.cancel_outlined, "$incorrectCount Incorrect", Colors.red.shade100),
                    _buildScoreStatItem(Icons.help_outline_outlined, "$skippedCount Skipped", Colors.grey.shade300),
                  ],
                ),
              ],
            ),
          );
        }
        
        final qIndex = _score != null ? index - 1 : index;
        final q = _questions[qIndex];
        return _buildQuestionCard(q, qIndex + 1);
      },
    );
  }

  Widget _buildScoreStatItem(IconData icon, String label, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard(QuizQuestion question, int number) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "QUESTION $number",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const Spacer(),
              _buildDifficultyBadge(question.difficulty),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            question.text,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: isDark ? Colors.white : const Color(0xFF1A1C1E),
            ),
          ),
          const SizedBox(height: 20),
          if (question.type == 'MCQ' && question.options != null) ...[
            ...question.options!.map((opt) => _buildOptionItem(question, opt, isDark)).toList(),
            if (question.selectedOptionId == null || question.selectedOptionId == 0 || question.selectedOptionId == -1)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  "Skipped / Not Answered",
                  style: TextStyle(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
          ],
          if (question.type != 'MCQ')
            _buildTextAnswer(question, isDark),
          
          if (question.explanation != null && question.explanation!.isNotEmpty) ...[
            const Divider(height: 32),
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 16, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  "EXPLANATION",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              question.explanation!,
              style: TextStyle(fontSize: 13, color: isDark ? Colors.white60 : Colors.grey.shade600, fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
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

  Widget _buildOptionItem(QuizQuestion question, QuizOption option, bool isDark) {
    final isSelected = question.selectedOptionId == option.id;
    final isCorrect = option.isCorrect;
    
    Color bgColor = isDark ? Colors.white.withOpacity(0.03) : Colors.grey.shade50;
    Color borderColor = isDark ? Colors.white10 : Colors.grey.shade200;
    IconData icon = Icons.radio_button_off;
    Color iconColor = isDark ? Colors.white24 : Colors.grey.shade400;

    if (isSelected && isCorrect) {
      bgColor = Colors.green.withOpacity(0.1);
      borderColor = Colors.green.withOpacity(0.3);
      icon = Icons.check_circle;
      iconColor = Colors.green;
    } else if (isSelected && !isCorrect) {
      bgColor = Colors.red.withOpacity(0.1);
      borderColor = Colors.red.withOpacity(0.3);
      icon = Icons.cancel;
      iconColor = Colors.red;
    } else if (isCorrect) {
      borderColor = Colors.green.withOpacity(0.3);
      icon = Icons.check_circle_outline;
      iconColor = Colors.green.withOpacity(0.5);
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
              option.text,
              style: TextStyle(
                fontSize: 14, 
                color: isDark ? Colors.white70 : Colors.black87,
                fontWeight: isSelected || isCorrect ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextAnswer(QuizQuestion question, bool isDark) {
    final studentAns = question.textAnswer ?? 'Not answered';
    final isCorrect = question.isCorrect ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Your Answer:", style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey.shade500)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isCorrect ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isCorrect ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3)),
          ),
          child: Text(
            studentAns,
            style: TextStyle(
              fontSize: 14, 
              fontWeight: FontWeight.bold,
              color: isCorrect ? Colors.green : Colors.red
            ),
          ),
        ),
      ],
    );
  }
}
