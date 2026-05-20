class NoteModel {
  final int id;
  final String userId;
  final String classId;
  final int subjectId;
  final String title;
  final String content;
  final String filePath;
  final String type;
  final String createdAt;
  final bool isPinned;
  final String subjectName;
  final int? semester;
  final String authorName;

  NoteModel({
    required this.id,
    required this.userId,
    required this.classId,
    required this.subjectId,
    this.semester,
    required this.title,
    required this.content,
    required this.filePath,
    required this.type,
    required this.createdAt,
    required this.isPinned,
    required this.subjectName,
    required this.authorName,
  });

  bool get isTask => type == 'TASK';

  factory NoteModel.fromJson(Map<String, dynamic> json) {
    return NoteModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: json['user_id']?.toString() ?? 'N/A',
      classId: json['class_id']?.toString() ?? '',
      subjectId: int.tryParse(json['subject_id']?.toString() ?? '0') ?? 0,
      semester: json['semester'] != null ? int.tryParse(json['semester'].toString()) : null,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      filePath: json['file_path'] ?? '',
      type: json['type'] ?? '',
      createdAt: json['created_at'] ?? '',
      isPinned: json['is_pinned'] == 1 || json['is_pinned'] == true,
      subjectName: json['subject_name'] ?? 'General',
      authorName: json['author_name'] ?? 'Teacher',
    );
  }
}
