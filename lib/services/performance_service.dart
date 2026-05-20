import 'dart:convert';
import 'package:http/http.dart' as http;
import 'smart_api_service.dart';

class PerformanceService {
  final SmartApiService _apiService = SmartApiService();

  Future<Map<String, dynamic>> getStudentPerformance({int? semester, String? classId, String? subjectId}) async {
    try {
      String endpoint = 'performance/student';
      List<String> queryParams = [];
      if (semester != null) queryParams.add('semester=$semester');
      if (classId != null) queryParams.add('class_id=$classId');
      if (subjectId != null && subjectId.isNotEmpty) queryParams.add('subject_id=$subjectId');
      if (queryParams.isNotEmpty) endpoint += '?${queryParams.join('&')}';
      final response = await _apiService.get(endpoint);
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final Map<String, dynamic> errorBody = json.decode(response.body);
        throw Exception(errorBody['message'] ?? "Error ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: $e");
    }
  }

  Future<Map<String, dynamic>> getContext() async {
    try {
      final response = await _apiService.get('performance/context');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception("Failed to load context");
      }
    } catch (e) {
      throw Exception("Network error: $e");
    }
  }

  Future<Map<String, dynamic>> getClassPerformance({String? classId, String? subjectId, int? semester}) async {
    try {
      String query = "";
      if (classId != null) query += "class_id=$classId";
      if (subjectId != null) {
        if (query.isNotEmpty) query += "&";
        query += "subject_id=$subjectId";
      }
      if (semester != null) {
        if (query.isNotEmpty) query += "&";
        query += "semester=$semester";
      }

      final endpoint = query.isNotEmpty ? 'performance/class?$query' : 'performance/class';
      final response = await _apiService.get(endpoint);
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final Map<String, dynamic> errorBody = json.decode(response.body);
        throw Exception(errorBody['message'] ?? "Error ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network error: $e");
    }
  }


}
