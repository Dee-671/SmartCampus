class DateSheetModel {
  final int id;
  final String course;
  final String semester;
  final String year;
  final String examType;
  final String classId;
  final bool isPublished;
  final String creatorName;
  final DateTime createdAt;
  final List<DateSheetEntry>? entries;

  DateSheetModel({
    required this.id,
    required this.course,
    required this.semester,
    required this.year,
    required this.examType,
    required this.classId,
    required this.isPublished,
    required this.creatorName,
    required this.createdAt,
    this.entries,
  });

  factory DateSheetModel.fromJson(Map<String, dynamic> json) {
    return DateSheetModel(
      id: int.parse(json['id'].toString()),
      course: json['course'] ?? '',
      semester: json['semester'].toString(),
      year: json['year'].toString(),
      examType: json['exam_type'] ?? '',
      classId: json['class_id'] ?? 'N/A',
      isPublished: (json['status'] == 'published' || json['published'] == 1),
      creatorName: json['creator_name'] ?? 'Admin',
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      entries: json['entries'] != null
          ? (json['entries'] as List).map((e) => DateSheetEntry.fromJson(e)).toList()
          : null,
    );
  }
}

class DateSheetEntry {
  final int id;
  final int dateSheetId;
  final String subjectName;
  final String subjectCode;
  final String examDate;
  final String startTime;
  final String endTime;
  final String room;
  final int teacherId;
  final String teacherName;

  DateSheetEntry({
    required this.id,
    required this.dateSheetId,
    required this.subjectName,
    required this.subjectCode,
    required this.examDate,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.teacherId,
    required this.teacherName,
  });

  factory DateSheetEntry.fromJson(Map<String, dynamic> json) {
    return DateSheetEntry(
      id: int.parse(json['id'].toString()),
      dateSheetId: int.parse(json['date_sheet_id'].toString()),
      subjectName: json['subject_name'] ?? '',
      subjectCode: json['subject_code'] ?? '',
      examDate: json['exam_date'] ?? '',
      startTime: json['start_time'] ?? '',
      endTime: json['end_time'] ?? '',
      room: json['room'] ?? '',
      teacherId: int.tryParse(json['teacher_id'].toString()) ?? 0,
      teacherName: json['teacher_name'] ?? '',
    );
  }
}
