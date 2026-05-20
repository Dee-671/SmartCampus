import 'dart:convert';

class QueryModel {
  final int id;
  final int userId;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String status;
  final DateTime createdAt;
  final DateTime? firstResponseAt;
  final DateTime? resolvedAt;
  final int? resolvedBy;
  final String? resolutionSummary;
  final String? raisedByName;
  final String? resolvedByName;

  QueryModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.firstResponseAt,
    this.resolvedAt,
    this.resolvedBy,
    this.resolutionSummary,
    this.raisedByName,
    this.resolvedByName,
  });

  factory QueryModel.fromJson(Map<String, dynamic> json) {
    return QueryModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      userId: json['user_id'] is int ? json['user_id'] : int.parse(json['user_id'].toString()),
      title: json['title'],
      description: json['description'],
      category: json['category'],
      priority: json['priority'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      firstResponseAt: json['first_response_at'] != null ? DateTime.parse(json['first_response_at']) : null,
      resolvedAt: json['resolved_at'] != null ? DateTime.parse(json['resolved_at']) : null,
      resolvedBy: json['resolved_by'] != null ? (json['resolved_by'] is int ? json['resolved_by'] : int.parse(json['resolved_by'].toString())) : null,
      resolutionSummary: json['resolution_summary'],
      raisedByName: json['raised_by_name'],
      resolvedByName: json['resolved_by_name'],
    );
  }
}

class QueryMessage {
  final int id;
  final int queryId;
  final int senderId;
  final String message;
  final String? attachmentPath;
  final DateTime timestamp;
  final String? senderName;
  final String? senderRole;

  QueryMessage({
    required this.id,
    required this.queryId,
    required this.senderId,
    required this.message,
    this.attachmentPath,
    required this.timestamp,
    this.senderName,
    this.senderRole,
  });

  factory QueryMessage.fromJson(Map<String, dynamic> json) {
    return QueryMessage(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      queryId: json['query_id'] is int ? json['query_id'] : int.parse(json['query_id'].toString()),
      senderId: json['sender_id'] is int ? json['sender_id'] : int.parse(json['sender_id'].toString()),
      message: json['message'],
      attachmentPath: json['attachment_path'],
      timestamp: DateTime.parse(json['timestamp']),
      senderName: json['sender_name'],
      senderRole: json['sender_role'],
    );
  }
}

class QueryHistoryEntry {
  final int id;
  final int queryId;
  final String action;
  final int performedBy;
  final String? remarks;
  final DateTime timestamp;
  final String? performedByName;

  QueryHistoryEntry({
    required this.id,
    required this.queryId,
    required this.action,
    required this.performedBy,
    this.remarks,
    required this.timestamp,
    this.performedByName,
  });

  factory QueryHistoryEntry.fromJson(Map<String, dynamic> json) {
    return QueryHistoryEntry(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      queryId: json['query_id'] is int ? json['query_id'] : int.parse(json['query_id'].toString()),
      action: json['action'],
      performedBy: json['performed_by'] is int ? json['performed_by'] : int.parse(json['performed_by'].toString()),
      remarks: json['remarks'],
      timestamp: DateTime.parse(json['timestamp']),
      performedByName: json['performed_by_name'],
    );
  }
}

class FAQModel {
  final int id;
  final String question;
  final String answer;
  final String category;
  final String roleVisibility;
  final int? subcategoryId;
  final String? subcategoryName;
  final bool isImportant;
  final bool isTrending;
  final int likes;
  final int dislikes;

  FAQModel({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    required this.roleVisibility,
    this.subcategoryId,
    this.subcategoryName,
    this.isImportant = false,
    this.isTrending = false,
    this.likes = 0,
    this.dislikes = 0,
  });

  factory FAQModel.fromJson(Map<String, dynamic> json) {
    return FAQModel(
      id: int.parse(json['id'].toString()),
      question: json['question'],
      answer: json['answer'],
      category: json['category'],
      roleVisibility: json['role_visibility'] ?? 'all',
      subcategoryId: json['subcategory_id'] != null ? int.parse(json['subcategory_id'].toString()) : null,
      subcategoryName: json['subcategory_name'],
      isImportant: (json['is_important'] == 1 || json['is_important'] == true),
      isTrending: (json['is_trending'] == 1 || json['is_trending'] == true),
      likes: int.parse((json['likes'] ?? 0).toString()),
      dislikes: int.parse((json['dislikes'] ?? 0).toString()),
    );
  }
}

class SupportSubcategory {
  final int id;
  final String name;
  final String mainCategory;

  SupportSubcategory({required this.id, required this.name, required this.mainCategory});

  factory SupportSubcategory.fromJson(Map<String, dynamic> json) {
    return SupportSubcategory(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: json['name'],
      mainCategory: json['main_category'],
    );
  }
}

class CampusContact {
  final int id;
  final String department;
  final String phone;
  final String email;

  CampusContact({
    required this.id,
    required this.department,
    required this.phone,
    required this.email,
  });

  factory CampusContact.fromJson(Map<String, dynamic> json) {
    return CampusContact(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      department: json['department'],
      phone: json['phone'],
      email: json['email'],
    );
  }
}
