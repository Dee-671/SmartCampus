class Quiz {
  final int id;
  final String title;
  final String subject;
  final String? topic;
  final String difficulty;
  final int maxMarks;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;
  final bool isSystemGenerated;
  final bool negativeMarking;
  final int attemptLimit;
  final String? attemptStatus;
  final double? attemptScore;
  final String classId;
  final int? subjectId;
  final bool perQuestionTimer;
  final int questionTimerSeconds;
  final String status; // draft, published, active
  final String type; // manual, auto
  final String createdBy; // teacher, system
  final String month;
  final int year;
  final int questionCount;
  final int semester;

  Quiz({
    required this.id,
    required this.title,
    required this.subject,
    this.topic,
    required this.difficulty,
    required this.maxMarks,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.isSystemGenerated,
    required this.negativeMarking,
    required this.attemptLimit,
    this.attemptStatus,
    this.attemptScore,
    required this.classId,
    this.subjectId,
    this.perQuestionTimer = false,
    this.questionTimerSeconds = 60,
    required this.status,
    required this.type,
    required this.createdBy,
    required this.month,
    required this.year,
    this.questionCount = 0,
    required this.semester,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    // Helper to safely parse dates
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null || value.toString().isEmpty || value.toString().startsWith('0000')) {
        return fallback;
      }
      try {
        return DateTime.parse(value.toString());
      } catch (e) {
        return fallback;
      }
    }

    // Helper to safely parse integers
    int parseInt(dynamic value, int fallback) {
      if (value == null || value.toString().isEmpty) return fallback;
      return int.tryParse(value.toString()) ?? fallback;
    }

    // Helper to safely parse doubles
    double parseDouble(dynamic value, double fallback) {
      if (value == null || value.toString().isEmpty) return fallback;
      return double.tryParse(value.toString()) ?? fallback;
    }

    return Quiz(
      id: parseInt(json['id'], 0),
      title: json['title'] ?? 'Untitled Quiz',
      subject: json['subject_name'] ?? 'General',
      topic: json['topic'],
      difficulty: json['difficulty_level'] ?? 'Mixed',
      maxMarks: parseInt(json['max_marks'], 0),
      startTime: parseDate(json['start_time'], DateTime.now()),
      endTime: parseDate(json['end_time'], DateTime.now().add(const Duration(days: 7))),
      durationMinutes: parseInt(json['duration_minutes'], 20),
      isSystemGenerated: json['is_system_generated'] == 1 || json['created_by'] == 'system',
      negativeMarking: json['negative_marking'] == 1 || json['negative_marking'] == true,
      attemptLimit: parseInt(json['attempt_limit'], 1),
      attemptStatus: json['attempt_status'],
      attemptScore: json['attempt_score'] != null ? parseDouble(json['attempt_score'], 0) : null,
      classId: json['class_id'] ?? 'N/A',
      subjectId: parseInt(json['subject_id'], 0),
      perQuestionTimer: json['per_question_timer'] == 1 || json['per_question_timer'] == true,
      questionTimerSeconds: parseInt(json['question_timer_seconds'], 60),
      status: json['status'] ?? 'active',
      type: json['type'] ?? 'manual',
      createdBy: json['created_by'] ?? 'teacher',
      month: json['month']?.toString() ?? '',
      year: parseInt(json['year'], DateTime.now().year),
      questionCount: parseInt(json['question_count'], 0),
      semester: parseInt(json['semester'], 6),
    );
  }
}

class QuizQuestion {
  final int id;
  final String text;
  final String type; // MCQ or OneWord
  final String difficulty;
  final String? explanation;
  final List<QuizOption>? options;
  final int? selectedOptionId;
  final String? textAnswer;
  final bool? isCorrect;

  QuizQuestion({
    required this.id,
    required this.text,
    required this.type,
    required this.difficulty,
    this.explanation,
    this.options,
    this.selectedOptionId,
    this.textAnswer,
    this.isCorrect,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      text: json['question_text']?.toString() ?? 'Question missing',
      type: json['question_type']?.toString() ?? 'MCQ',
      difficulty: json['difficulty']?.toString() ?? 'Medium',
      explanation: json['explanation']?.toString(),
      options: json['options'] != null
          ? (json['options'] as List).map((o) => QuizOption.fromJson(o)).toList()
          : null,
      selectedOptionId: int.tryParse(json['selected_option_id']?.toString() ?? ''),
      textAnswer: json['text_answer']?.toString(),
      isCorrect: json['is_correct'] == 1 || json['is_correct'] == true,
    );
  }
}

class QuizOption {
  final int id;
  final String text;
  final bool isCorrect;

  QuizOption({required this.id, required this.text, this.isCorrect = false});

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      text: json['option_text']?.toString() ?? '',
      isCorrect: json['is_correct'].toString() == '1' || json['is_correct'] == true || json['is_correct'].toString().toLowerCase() == 'true',
    );
  }
}

class QuizAttemptResult {
  final double score;
  final int total;

  QuizAttemptResult({required this.score, required this.total});

  factory QuizAttemptResult.fromJson(Map<String, dynamic> json) {
    return QuizAttemptResult(
      score: double.tryParse(json['score']?.toString() ?? '0') ?? 0,
      total: int.tryParse(json['total']?.toString() ?? '0') ?? 0,
    );
  }
}

class QuizHistoryItem {
  final int id;
  final String title;
  final String subject;
  final double score;
  final DateTime submitTime;

  QuizHistoryItem({
    required this.id,
    required this.title,
    required this.subject,
    required this.score,
    required this.submitTime,
  });

  factory QuizHistoryItem.fromJson(Map<String, dynamic> json) {
    return QuizHistoryItem(
      id: int.tryParse(json['quiz_id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? 'Untitled',
      subject: json['subject_name']?.toString() ?? 'General',
      score: double.tryParse(json['score']?.toString() ?? '0') ?? 0,
      submitTime: DateTime.tryParse(json['submit_time']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
