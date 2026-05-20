class DateSheet {
  final int id;
  final String classId;
  final String course;
  final int semester;
  final int year;
  final String examType;
  final bool published;
  final String status;
  final String? pdfPath;
  final String? creatorName;
  final DateTime createdAt;
  final List<DateSheetEntry> entries;

  DateSheet({
    required this.id,
    required this.classId,
    required this.course,
    required this.semester,
    required this.year,
    required this.examType,
    required this.published,
    required this.status,
    this.pdfPath,
    this.creatorName,
    required this.createdAt,
    this.entries = const [],
  });

  factory DateSheet.fromJson(Map<String, dynamic> json) {
    return DateSheet(
      id: int.parse(json['id'].toString()),
      classId: json['class_id'] ?? 'N/A',
      course: json['course'] ?? '',
      semester: int.tryParse(json['semester']?.toString() ?? '1') ?? 1,
      year: int.tryParse(json['year']?.toString() ?? DateTime.now().year.toString()) ?? DateTime.now().year,
      examType: json['exam_type'] ?? '',
      published: (json['status']?.toString().trim().toLowerCase() == 'published'),
      status: (json['status']?.toString().trim().toLowerCase() != null && json['status'].toString().trim().isNotEmpty) 
          ? json['status'].toString().trim().toLowerCase() 
          : (json['published'].toString() == '1' ? 'published' : 'draft'),
      pdfPath: json['pdf_path'],
      creatorName: json['creator_name'],
      createdAt: DateTime.parse(json['created_at']),
      entries: (json['entries'] as List? ?? [])
          .map((e) => DateSheetEntry.fromJson(e))
          .toList(),
    );
  }
}

class DateSheetEntry {
  final int id;
  final int dateSheetId;
  final String subjectName;
  final int? subjectId;
  final int teacherId;
  final String? teacherName;
  final String examDate;
  final String startTime;
  final String endTime;
  final String room;
  final String status;
  final String? previousTiming;

  DateSheetEntry({
    required this.id,
    required this.dateSheetId,
    required this.subjectName,
    this.subjectId,
    required this.teacherId,
    this.teacherName,
    required this.examDate,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.status,
    this.previousTiming,
  });

  factory DateSheetEntry.fromJson(Map<String, dynamic> json) {
    return DateSheetEntry(
      id: int.parse(json['id'].toString()),
      dateSheetId: int.parse(json['date_sheet_id'].toString()),
      subjectName: json['subject_name'] ?? '',
      subjectId: json['subject_id'] != null ? int.parse(json['subject_id'].toString()) : null,
      teacherId: int.parse(json['teacher_id'].toString()),
      teacherName: json['teacher_name'],
      examDate: json['exam_date'] ?? '',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      room: json['room'] ?? '',
      status: json['status'] ?? 'Scheduled',
      previousTiming: json['previous_timing'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date_sheet_id': dateSheetId,
      'subject_name': subjectName,
      'subject_id': subjectId,
      'teacher_id': teacherId,
      'exam_date': examDate,
      'start_time': startTime,
      'end_time': endTime,
      'room': room,
    };
  }
}

class DateSheetAuditLog {
  final int id;
  final String action;
  final String details;
  final String performerName;
  final DateTime createdAt;

  DateSheetAuditLog({
    required this.id,
    required this.action,
    required this.details,
    required this.performerName,
    required this.createdAt,
  });

  factory DateSheetAuditLog.fromJson(Map<String, dynamic> json) {
    return DateSheetAuditLog(
      id: int.parse(json['id'].toString()),
      action: json['action'] ?? '',
      details: json['details'] ?? '',
      performerName: json['performer_name'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
