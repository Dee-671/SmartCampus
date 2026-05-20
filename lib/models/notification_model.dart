enum NotificationType { Alert, Reminder, Success, Quiz }

class NotificationModel {
  final int id;
  final int userId;
  final String title;
  final String message;
  final NotificationType type;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: int.parse(json['id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: _parseType(json['type']),
      isRead: (json['is_read']?.toString() == '1'),
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  static NotificationType _parseType(String? type) {
    switch (type) {
      case 'Reminder': return NotificationType.Reminder;
      case 'Success': return NotificationType.Success;
      case 'Quiz': return NotificationType.Quiz;
      default: return NotificationType.Alert;
    }
  }
}

class PendingTaskModel {
  final String title;
  final String deadline;
  final String category;
  final double priority; // 0.0 to 1.0

  PendingTaskModel({
    required this.title,
    required this.deadline,
    required this.category,
    required this.priority,
  });
}
