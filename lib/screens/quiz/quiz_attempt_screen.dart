import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/quiz_service.dart';
import '../../models/quiz_models.dart';
import 'quiz_result_screen.dart';

class QuizAttemptScreen extends StatefulWidget {
  final Quiz quiz;
  final int attemptId;
  const QuizAttemptScreen({super.key, required this.quiz, required this.attemptId});

  @override
  State<QuizAttemptScreen> createState() => _QuizAttemptScreenState();
}

class _QuizAttemptScreenState extends State<QuizAttemptScreen> {
  final QuizService _quizService = QuizService();
  bool _isLoading = true;
  int? _attemptId;
  List<QuizQuestion> _questions = [];
  int _currentQuestionIndex = 0;
  
  // Quiz State
  Map<int, dynamic> _answers = {}; // questionId: selectedOptionId or textAnswer
  Timer? _timer;
  int _secondsRemaining = 0;
  
  @override
  void initState() {
    super.initState();
    _startQuiz();
  }

  Future<void> _startQuiz() async {
    setState(() => _isLoading = true);
    try {
      _attemptId = widget.attemptId;

      // 2. Fetch Quiz Questions
      final details = await _quizService.fetchQuizDetails(widget.quiz.id);
      final questionsList = (details['questions'] as List)
          .map((q) => QuizQuestion.fromJson(q))
          .toList();

      setState(() {
        _questions = questionsList;
        _isLoading = false;
        _secondsRemaining = widget.quiz.durationMinutes * 60;
      });

      _startTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
        Navigator.pop(context);
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        _submitQuiz();
      }
    });
  }

  Future<void> _submitQuiz() async {
    if (_attemptId == null) return;
    
    // Stop timer
    _timer?.cancel();
    
    // Show Loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    // Format answers for API
    List<Map<String, dynamic>> formattedAnswers = [];
    _answers.forEach((qId, value) {
      if (value is int) {
        formattedAnswers.add({'question_id': qId, 'selected_option_id': value});
      } else {
        formattedAnswers.add({'question_id': qId, 'text_answer': value.toString()});
      }
    });

    try {
      final result = await _quizService.submitAttempt(_attemptId!, formattedAnswers);
      if (mounted) {
        Navigator.pop(context); // Pop loading
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QuizResultScreen(result: result!, quiz: widget.quiz),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Pop loading
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Submission Error: $e")));
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    int mins = seconds ~/ 60;
    int secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_questions.isEmpty) return const Scaffold(body: Center(child: Text("No questions found.")));

    final question = _questions[_currentQuestionIndex];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.quiz.title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black, fontSize: 18)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? (isDark ? const Color(0xFF1E293B) : Colors.white),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black),
          onPressed: () => _showExitWarning(),
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(right: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _secondsRemaining < 60 ? Colors.red.shade50 : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 18, color: _secondsRemaining < 60 ? Colors.red : Colors.blue),
                const SizedBox(width: 4),
                Text(
                  _formatTime(_secondsRemaining),
                  style: TextStyle(
                    fontWeight: FontWeight.bold, 
                    color: _secondsRemaining < 60 ? Colors.red : Colors.blue
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / _questions.length,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF5A7BFF)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF5A7BFF).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "Question ${_currentQuestionIndex + 1} of ${_questions.length}",
                          style: const TextStyle(color: Color(0xFF5A7BFF), fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(question.difficulty).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _getDifficultyColor(question.difficulty).withOpacity(0.2)),
                        ),
                        child: Text(
                          "${question.difficulty.toUpperCase()} • ${_getDifficultyMarks(question.difficulty)} ${_getDifficultyMarks(question.difficulty) == 1 ? 'Mark' : 'Marks'}",
                          style: TextStyle(
                            color: _getDifficultyColor(question.difficulty), 
                            fontWeight: FontWeight.bold, 
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    question.text,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.4, color: isDark ? Colors.white : const Color(0xFF2D3142)),
                  ),
                  const SizedBox(height: 32),
                  if (question.type == 'MCQ')
                    ...question.options!.map((opt) => _buildOptionCard(question.id, opt, isDark))
                  else
                    _buildTextInputField(question.id, isDark),
                ],
              ),
            ),
          ),
          _buildBottomNav(isDark),
        ],
      ),
    );
  }

  Widget _buildOptionCard(int questionId, QuizOption option, bool isDark) {
    bool isSelected = _answers[questionId] == option.id;

    return GestureDetector(
      onTap: () {
        setState(() => _answers[questionId] = option.id);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.1) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white24 : Colors.grey.shade400), width: 2),
                color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
              ),
              child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                option.text,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextInputField(int questionId, bool isDark) {
    return TextField(
      onChanged: (val) => _answers[questionId] = val,
      controller: TextEditingController(text: _answers[questionId] ?? ""),
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        hintText: "Type your answer here...",
        hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.grey),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildBottomNav(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentQuestionIndex > 0)
            TextButton(
              onPressed: () => setState(() => _currentQuestionIndex--),
              child: Text("Back", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontWeight: FontWeight.bold)),
            )
          else
            const SizedBox(width: 80),
          
          ElevatedButton(
            onPressed: () {
              if (_currentQuestionIndex < _questions.length - 1) {
                setState(() => _currentQuestionIndex++);
              } else {
                _showSubmitConfirmation();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(
              _currentQuestionIndex == _questions.length - 1 ? "Submit" : "Next",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy': return Colors.green;
      case 'medium': return Colors.orange;
      case 'hard': return Colors.red;
      default: return Colors.blue;
    }
  }

  int _getDifficultyMarks(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy': return 1;
      case 'hard': return 3;
      case 'medium':
      default:
        return 2;
    }
  }

  void _showSubmitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Submit Quiz?"),
        content: Text("You have answered ${_answers.length} out of ${_questions.length} questions."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Keep Reviewing")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitQuiz();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5A7BFF),
              foregroundColor: Colors.white,
            ),
            child: const Text("Confirm Submit"),
          ),
        ],
      ),
    );
  }

  void _showExitWarning() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Exit Quiz?"),
        content: const Text("Your progress will NOT be saved if you exit now. Are you sure?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Stay")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("Exit", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
