import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/quiz_models.dart';
import '../../services/quiz_service.dart';

class CreateQuizScreen extends StatefulWidget {
  final int subjectId;
  final String classId;
  final int semester;
  final String initialTitle;

  const CreateQuizScreen({
    super.key,
    required this.subjectId,
    required this.classId,
    required this.semester,
    required this.initialTitle,
  });

  @override
  State<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen> {
  final QuizService _quizService = QuizService();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _topicController = TextEditingController();
  
  List<Map<String, dynamic>> _questions = [];
  bool _isLoading = false;
  int? _teacherId;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialTitle;
    _loadIds();
    _addQuestion(); // Start with one question
  }

  Future<void> _loadIds() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _teacherId = int.tryParse(prefs.getString("teacherId") ?? "");
      _userId = int.tryParse(prefs.getString("studentId") ?? "");
    });
  }

  void _addQuestion() {
    setState(() {
      _questions.add({
        'question_text': '',
        'question_type': 'MCQ',
        'difficulty': 'Medium',
        'explanation': '',
        'correct_answer': '',
        'options': [
          {'option_text': '', 'is_correct': true},
          {'option_text': '', 'is_correct': false},
          {'option_text': '', 'is_correct': false},
          {'option_text': '', 'is_correct': false},
        ],
      });
    });
  }

  void _removeQuestion(int index) {
    if (_questions.length > 1) {
      setState(() => _questions.removeAt(index));
    }
  }

  Future<void> _saveQuiz() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Check if all MCQs have a correct answer selected and non-empty options
    for (var q in _questions) {
      if (q['question_text'].isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all question texts")));
        return;
      }
      if (q['question_type'] == 'MCQ') {
        bool hasCorrect = q['options'].any((o) => o['is_correct'] == true);
        if (!hasCorrect) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Each MCQ must have one correct option")));
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    // Prepare questions data (convert bool to int for DB compatibility)
    final formattedQuestions = _questions.map((q) {
      final newQ = Map<String, dynamic>.from(q);
      if (newQ['options'] != null) {
        newQ['options'] = (newQ['options'] as List).map((o) {
          final newO = Map<String, dynamic>.from(o);
          newO['is_correct'] = (newO['is_correct'] == true) ? 1 : 0;
          return newO;
        }).toList();
      }
      return newQ;
    }).toList();

    final data = {
      'teacher_id': _teacherId,
      'user_id': _userId, 
      'subject_id': widget.subjectId,
      'class_id': widget.classId,
      'semester': widget.semester,
      'title': _titleController.text,
      'topic': _topicController.text,
      'start_time': DateTime.now().toIso8601String(),
      'end_time': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      'questions': formattedQuestions,
      'month': "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}",
      'year': DateTime.now().year,
    };

    debugPrint("Sending Quiz Data: ${json.encode(data)}");

    final result = await _quizService.createQuiz(data);
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Quiz created successfully"), backgroundColor: Colors.green));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Failed: ${result['message']}"),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Build Manual Quiz"),
        actions: [
          _isLoading 
            ? const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: Colors.indigo, strokeWidth: 2))
            : TextButton.icon(
                onPressed: _saveQuiz,
                icon: const Icon(Icons.check, color: Colors.indigo),
                label: const Text("SAVE", style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
              ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderFields(),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Questions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton.icon(onPressed: _addQuestion, icon: const Icon(Icons.add), label: const Text("Add Question")),
                ],
              ),
              const SizedBox(height: 12),
              ..._questions.asMap().entries.map((e) => _buildQuestionCard(e.key, e.value)),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderFields() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
        children: [
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: "Quiz Title"),
            validator: (v) => v!.isEmpty ? "Title required" : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _topicController,
            decoration: const InputDecoration(labelText: "Topic (Optional)"),
          ),
        ],
      ),),
    );
  }

  Widget _buildQuestionCard(int index, Map<String, dynamic> q) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(child: Text("${index + 1}")),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    value: q['question_type'],
                    items: const [
                      DropdownMenuItem(value: 'MCQ', child: Text("Multiple Choice")),
                      DropdownMenuItem(value: 'OneWord', child: Text("One Word")),
                    ],
                    onChanged: (val) => setState(() => q['question_type'] = val),
                  ),
                ),
                IconButton(onPressed: () => _removeQuestion(index), icon: const Icon(Icons.delete_outline, color: Colors.red)),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              decoration: const InputDecoration(labelText: "Question Text"),
              maxLines: 2,
              onChanged: (val) => q['question_text'] = val,
            ),
            const SizedBox(height: 16),
            if (q['question_type'] == 'MCQ') _buildMCQOptions(q) else _buildOneWordInput(q),
          ],
        ),
      ),
    );
  }

  Widget _buildMCQOptions(Map<String, dynamic> q) {
    return Column(
      children: [
        ...(q['options'] as List).asMap().entries.map((e) {
          int optIndex = e.key;
          var opt = e.value;
          return Row(
            children: [
              Radio<bool>(
                value: true,
                groupValue: opt['is_correct'],
                onChanged: (val) {
                  setState(() {
                    for (var o in q['options']) {
                      o['is_correct'] = false;
                    }
                    opt['is_correct'] = true;
                  });
                },
              ),
              Expanded(
                child: TextFormField(
                  decoration: InputDecoration(hintText: "Option ${optIndex + 1}"),
                  onChanged: (val) => opt['option_text'] = val,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildOneWordInput(Map<String, dynamic> q) {
    return TextFormField(
      decoration: const InputDecoration(labelText: "Correct Answer", hintText: "Exact word(s) to match"),
      onChanged: (val) => q['correct_answer'] = val,
    );
  }
}
