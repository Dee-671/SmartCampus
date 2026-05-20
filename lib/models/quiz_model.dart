class Quiz {
  final int id;
  final int? teacherId;
  final int subjectId;
  final String subjectName;
  final String classId;
  final String title;
  final String topic;
  final String difficultyLevel;
  final int maxMarks;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;
  final bool isSystemGenerated;
  final bool negativeMarking;
  final int attemptLimit;
  final String? attemptStatus;
  final double? score;

  Quiz({
    required this.id,
    this.teacherId,
    required this.subjectId,
    required this.subjectName,
    required this.classId,
    required this.title,
    required this.topic,
    required this.difficultyLevel,
    required this.maxMarks,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.isSystemGenerated,
    required this.negativeMarking,
    required this.attemptLimit,
    this.attemptStatus,
    this.score,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: int.parse(json['id'].toString()),
      teacherId: json['teacher_id'] != null ? int.tryParse(json['teacher_id'].toString()) : null,
      subjectId: int.parse(json['subject_id'].toString()),
      subjectName: json['subject_name'] ?? 'Subject',
      classId: json['class_id'] ?? '',
      title: json['title'] ?? '',
      topic: json['topic'] ?? '',
      difficultyLevel: json['difficulty_level'] ?? 'Mixed',
      maxMarks: int.parse(json['max_marks']?.toString() ?? '15'),
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      durationMinutes: int.parse(json['duration_minutes']?.toString() ?? '20'),
      isSystemGenerated: (json['is_system_generated']?.toString() == '1'),
      negativeMarking: (json['negative_marking']?.toString() == '1'),
      attemptLimit: int.parse(json['attempt_limit']?.toString() ?? '1'),
      attemptStatus: json['attempt_status'],
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : null,
    );
  }
}

class QuizQuestion {
  final int id;
  final String text;
  final String type;
  final String difficulty;
  final String? explanation;
  final String? correctAnswer; // For OneWord
  final List<QuizOption> options;

  QuizQuestion({
    required this.id,
    required this.text,
    required this.type,
    required this.difficulty,
    this.explanation,
    this.correctAnswer,
    required this.options,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    var opts = (json['options'] as List?)?.map((o) => QuizOption.fromJson(o)).toList() ?? [];
    return QuizQuestion(
      id: int.parse(json['id'].toString()),
      text: json['question_text'] ?? '',
      type: json['question_type'] ?? 'MCQ',
      difficulty: json['difficulty'] ?? 'Easy',
      explanation: json['explanation'],
      correctAnswer: json['correct_answer'],
      options: opts,
    );
  }
}

class QuizOption {
  final int id;
  final String text;
  final bool isCorrect;

  QuizOption({
    required this.id,
    required this.text,
    this.isCorrect = false,
  });

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      id: int.parse(json['id'].toString()),
      text: json['option_text'] ?? '',
      isCorrect: (json['is_correct']?.toString() == '1'),
    );
  }
}

class QuizAttempt {
  final int id;
  final String studentId;
  final int quizId;
  final double score;
  final String status;
  final DateTime startTime;
  final DateTime? submitTime;
  final int timeTakenSeconds;

  QuizAttempt({
    required this.id,
    required this.studentId,
    required this.quizId,
    required this.score,
    required this.status,
    required this.startTime,
    this.submitTime,
    required this.timeTakenSeconds,
  });

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      id: int.parse(json['id'].toString()),
      studentId: json['student_id'],
      quizId: int.parse(json['quiz_id'].toString()),
      score: double.tryParse(json['score']?.toString() ?? '0') ?? 0,
      status: json['status'] ?? 'In-Progress',
      startTime: DateTime.parse(json['start_time']),
      submitTime: json['submit_time'] != null ? DateTime.parse(json['submit_time']) : null,
      timeTakenSeconds: int.parse(json['time_taken_seconds']?.toString() ?? '0'),
    );
  }
}
