class AnnouncementModel {
  final int id;
  final int creatorId;
  final String creatorName;
  final String title;
  final String content;
  final String type;
  final String priority;
  final String? filePath;
  final DateTime? scheduledAt;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final bool isRead;

  AnnouncementModel({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    required this.title,
    required this.content,
    required this.type,
    required this.priority,
    this.filePath,
    this.scheduledAt,
    this.expiresAt,
    required this.createdAt,
    required this.isRead,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: int.parse(json['id'].toString()),
      creatorId: int.parse(json['creator_id'].toString()),
      creatorName: json['creator_name'] ?? 'System',
      title: json['title'],
      content: json['content'],
      type: json['type'],
      priority: json['priority'],
      filePath: json['file_path'],
      scheduledAt: json['scheduled_at'] != null ? DateTime.parse(json['scheduled_at']) : null,
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      isRead: json['is_read'] == 1 || json['is_read'] == true,
    );
  }
}
