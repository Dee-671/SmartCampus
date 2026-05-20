import 'dart:convert';

class QuestionPaper {
  final int id;
  final int? teacherId;
  final int subjectId;
  final String title;
  final String classId;
  final int semester;
  final int year;
  final String examType;
  final int totalMarks;
  final int durationMinutes;
  final String? filePath;
  final String? content;
  final String sourceType;
  final bool isVerified;
  final int accessCount;
  final DateTime createdAt;
  final String? subjectName;
  final String? subjectCode;
  final String? teacherName;

  QuestionPaper({
    required this.id,
    this.teacherId,
    required this.subjectId,
    required this.title,
    required this.classId,
    required this.semester,
    required this.year,
    required this.examType,
    required this.totalMarks,
    required this.durationMinutes,
    this.filePath,
    this.content,
    required this.sourceType,
    required this.isVerified,
    required this.accessCount,
    required this.createdAt,
    this.subjectName,
    this.subjectCode,
    this.teacherName,
  });

  factory QuestionPaper.fromJson(Map<String, dynamic> json) {
    return QuestionPaper(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      teacherId: json['teacher_id'] != null ? (json['teacher_id'] is int ? json['teacher_id'] : int.parse(json['teacher_id'].toString())) : null,
      subjectId: json['subject_id'] is int ? json['subject_id'] : int.parse(json['subject_id'].toString()),
      title: json['title'],
      classId: json['class_id'],
      semester: json['semester'] is int ? json['semester'] : int.parse(json['semester'].toString()),
      year: json['year'] is int ? json['year'] : int.parse(json['year'].toString()),
      examType: json['exam_type'],
      totalMarks: json['total_marks'] is int ? json['total_marks'] : int.parse(json['total_marks'].toString()),
      durationMinutes: json['duration_minutes'] is int ? json['duration_minutes'] : int.parse(json['duration_minutes'].toString()),
      filePath: json['file_path'],
      content: json['content'],
      sourceType: json['source_type'] ?? 'Teacher',
      isVerified: (json['is_verified'] == 1 || json['is_verified'] == true),
      accessCount: json['access_count'] is int ? json['access_count'] : int.parse(json['access_count'].toString()),
      createdAt: DateTime.parse(json['created_at']),
      subjectName: json['subject_name'],
      subjectCode: json['subject_code'],
      teacherName: json['teacher_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'subject_id': subjectId,
      'title': title,
      'class_id': classId,
      'semester': semester,
      'year': year,
      'exam_type': examType,
      'total_marks': totalMarks,
      'duration_minutes': durationMinutes,
      'file_path': filePath,
      'content': content,
      'source_type': sourceType,
      'is_verified': isVerified ? 1 : 0,
      'access_count': accessCount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  double get confidenceLevel {
    if (sourceType == 'Teacher') return 1.0;
    if (sourceType == 'External') return isVerified ? 0.9 : 0.7;
    return isVerified ? 0.8 : 0.5;
  }
}
