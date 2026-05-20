import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/support_model.dart';

class SupportApiService {
  String get baseUrl => AppConfig.baseUrl;

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('session_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<QueryModel>> fetchQueries({int? userId, String role = 'student', String? status, String? category}) async {
    String url = '${baseUrl}support/list?role=$role';
    if (userId != null) url += '&user_id=$userId';
    if (status != null) url += '&status=$status';
    if (category != null) url += '&category=$category';

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return (data['data'] as List).map((q) => QueryModel.fromJson(q)).toList();
      }
    }
    throw Exception('Failed to load queries');
  }

  Future<Map<String, dynamic>> fetchQueryDetails(int queryId) async {
    final response = await http.get(
      Uri.parse('${baseUrl}support/details?query_id=$queryId'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return data['data'];
      }
    }
    throw Exception('Failed to load query details');
  }

  Future<bool> createQuery({
    required int userId,
    required String title,
    required String description,
    required String category,
    required String priority,
  }) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/create'),
      headers: await _getHeaders(),
      body: json.encode({
        'user_id': userId,
        'title': title,
        'description': description,
        'category': category,
        'priority': priority,
      }),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<bool> postMessage({
    required int queryId,
    required int senderId,
    required String message,
    String? attachmentPath,
  }) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/add-message'),
      headers: await _getHeaders(),
      body: json.encode({
        'query_id': queryId,
        'sender_id': senderId,
        'message': message,
        'attachment_path': attachmentPath,
      }),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<bool> updateStatus({
    required int queryId,
    required String status,
    required int performedBy,
    String remarks = '',
    String? summary,
  }) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/update-status'),
      headers: await _getHeaders(),
      body: json.encode({
        'query_id': queryId,
        'status': status,
        'performed_by': performedBy,
        'remarks': remarks,
        'resolution_summary': summary,
      }),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

    Future<bool> deleteQuery(int queryId) async {
        final response = await http.post(
          Uri.parse('${baseUrl}support/delete'),
          headers: await _getHeaders(),
          body: json.encode({'query_id': queryId}),
        );
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          return data['success'] == true;
        }
        return false;
    }

    Future<List<FAQModel>> fetchFAQs({String search = '', String category = '', String role = 'all', int? subId}) async {
    String url = '${baseUrl}support/faqs?search=$search&category=$category&role=$role';
    if (subId != null) url += '&subcategory_id=$subId';
    
    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return (data['data'] as List).map((f) => FAQModel.fromJson(f)).toList();
      }
    }
    throw Exception('Failed to load FAQs');
  }

  Future<List<SupportSubcategory>> fetchSubcategories({String? mainCategory}) async {
    String url = '${baseUrl}support/subcategories';
    if (mainCategory != null) url += '?category=$mainCategory';
    
    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return (data['data'] as List).map((s) => SupportSubcategory.fromJson(s)).toList();
      }
    }
    throw Exception('Failed to load subcategories');
  }

  Future<bool> createFAQ(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/faqs/create'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<bool> updateFAQ(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/faqs/update'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<bool> submitFAQFeedback(int faqId, int userId, String type) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/faqs/feedback'),
      headers: await _getHeaders(),
      body: json.encode({
        'faq_id': faqId,
        'user_id': userId,
        'feedback': type,
      }),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<Map<String, dynamic>> searchSupport(String query, int userId, String role) async {
    final response = await http.get(
      Uri.parse('${baseUrl}support/search?query=$query&user_id=$userId&role=$role'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return data['data'];
      }
    }
    throw Exception('Search failed');
  }

  Future<bool> deleteFAQ(int id) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/faqs/delete'),
      headers: await _getHeaders(),
      body: json.encode({'id': id}),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<bool> createSubcategory(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${baseUrl}support/subcategories/create'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true;
    }
    return false;
  }

  Future<List<CampusContact>> fetchContacts() async {
    final response = await http.get(
      Uri.parse('${baseUrl}support/contacts'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return (data['data'] as List).map((c) => CampusContact.fromJson(c)).toList();
      }
    }
    throw Exception('Failed to load contacts');
  }

  Future<Map<String, dynamic>> fetchAnalytics() async {
    final response = await http.get(
      Uri.parse('${baseUrl}support/analytics'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return data['data'];
      }
    }
    throw Exception('Failed to load analytics');
  }
}
