class TimetableEntry {
  final int id;
  final String day;
  final String startTime;
  final String endTime;
  final int subjectId;
  final String subject;
  final int teacherId;
  final String teacher;
  final String classId;
  final int semester;
  final String room;

  const TimetableEntry({
    required this.id,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.subjectId,
    required this.subject,
    required this.teacherId,
    required this.teacher,
    required this.classId,
    required this.semester,
    required this.room,
  });

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      id: int.tryParse(json['id'].toString()) ?? 0,
      day: json['day']?.toString() ?? '',
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      subjectId: int.tryParse(json['subject_id'].toString()) ?? 0,
      subject: json['subject_name']?.toString() ?? 'Unknown',
      teacherId: int.tryParse(json['teacher_id'].toString()) ?? 0,
      teacher: json['teacher_name']?.toString() ?? json['teacher']?.toString() ?? 'Kashish Sharma',
      classId: json['class_id']?.toString() ?? '',
      semester: int.tryParse(json['semester']?.toString() ?? '1') ?? 1,
      room: json['room']?.toString() ?? 'N/A',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'day': day,
      'start_time': startTime,
      'end_time': endTime,
      'subject_id': subjectId,
      'teacher_id': teacherId,
      'class_id': classId,
      'semester': semester,
      'room': room,
    };
  }
}
