import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/question_paper_model.dart';
import '../config/app_config.dart';
import 'smart_api_service.dart';

class QuestionPaperService {
  final SmartApiService _apiService = SmartApiService();

  Future<List<QuestionPaper>> getPapers({
    int? subjectId,
    int? semester,
    int? year,
    String? examType,
    String? query,
  }) async {
    String endpoint = 'papers/list?';
    if (subjectId != null) endpoint += 'subject_id=$subjectId&';
    if (semester != null) endpoint += 'semester=$semester&';
    if (year != null) endpoint += 'year=$year&';
    if (examType != null) endpoint += 'exam_type=$examType&';
    if (query != null) endpoint += 'query=$query&';

    final response = await _apiService.get(endpoint);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true || data['status'] == 'success') {
        return (data['data'] as List)
            .map((json) => QuestionPaper.fromJson(json))
            .toList();
      }
    }
    return [];
  }

  Future<Map<String, dynamic>> uploadPaper({
    required int subjectId,
    required String title,
    required String classId,
    required int semester,
    required int year,
    required String examType,
    required int totalMarks,
    required int durationMinutes,
    required String filePath,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Use studentId as fallback because in this app 'studentId' key often stores the numeric user_id
      final teacherId = prefs.getString('teacherId') ?? prefs.getString('studentId') ?? ''; 
      if (teacherId.isEmpty) return {"success": false, "message": "Session expired. Please log in again."};
      
      final url = Uri.parse("${AppConfig.baseUrl}papers/upload"); 
      var request = http.MultipartRequest('POST', url);
      
      // Add Authorization Header
      final token = prefs.getString('session_token') ?? '';
      if (token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      final userId = prefs.getString('studentId') ?? ''; 
      request.fields['user_id'] = userId;
      request.fields['teacher_id'] = teacherId;
      request.fields['subject_id'] = subjectId.toString();
      request.fields['title'] = title;
      request.fields['class_id'] = classId;
      request.fields['semester'] = semester.toString();
      request.fields['year'] = year.toString();
      request.fields['exam_type'] = examType;
      request.fields['total_marks'] = totalMarks.toString();
      request.fields['duration_minutes'] = durationMinutes.toString();

      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final data = json.decode(response.body);

      if (response.statusCode == 200) {
        return {
          "success": data['status'] == 'success' || data['success'] == true,
          "message": data['message'] ?? (data['status'] == 'success' ? "Upload successful" : "Upload failed")
        };
      } else {
        return {
          "success": false,
          "message": data['message'] ?? "Server error (${response.statusCode})"
        };
      }
    } catch (e) {
      return {
        "success": false,
        "message": "Connection failed: Check your internet or server status."
      };
    }
  }

  Future<bool> toggleBookmark(int paperId) async {
    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('studentId') ?? '';
    final response = await _apiService.get('papers/bookmark?student_id=$studentId&paper_id=$paperId');
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true || data['status'] == 'success';
    }
    return false;
  }

  Future<bool> verifyPaper(int id) async {
    final response = await _apiService.get('papers/verify?id=$id');
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['success'] == true || data['status'] == 'success';
    }
    return false;
  }

  Future<List<QuestionPaper>> getTrending() async {
    final response = await _apiService.get('papers/analytics');
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['success'] == true || data['status'] == 'success') {
        return (data['data'] as List)
            .map((json) => QuestionPaper.fromJson(json))
            .toList();
      }
    }
    return [];
  }

  Future<Map<String, dynamic>> updatePaper({
    required int id,
    Map<String, dynamic>? data,
    String? filePath,
  }) async {
    try {
      if (filePath != null) {
        final url = Uri.parse("${AppConfig.baseUrl}papers/update");
        var request = http.MultipartRequest('POST', url);
        request.fields['id'] = id.toString();
        
        data?.forEach((key, value) {
          if (value != null) request.fields[key] = value.toString();
        });
        
        request.files.add(await http.MultipartFile.fromPath('file', filePath));
        
        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);
        final decoded = json.decode(response.body);
        return {
          "success": decoded['status'] == 'success' || decoded['success'] == true,
          "message": decoded['message'] ?? "Update successful"
        };
      } else {
        final response = await _apiService.post('papers/update', {
          'id': id,
          ...?data,
        });
        final decoded = json.decode(response.body);
        return {
          "success": decoded['status'] == 'success' || decoded['success'] == true,
          "message": decoded['message'] ?? "Update successful"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Update failed: $e"};
    }
  }

  Future<http.Response?> getPapersRaw(String endpoint) async {
    return await _apiService.get(endpoint);
  }

  Future<Map<String, dynamic>> deletePaper(int id) async {
    final response = await _apiService.get('papers/delete?id=$id');
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return {
        "success": data['status'] == 'success' || data['success'] == true,
        "message": data['message'] ?? "Deleted"
      };
    }
    return {"success": false, "message": "Failed to delete"};
  }

  Future<void> incrementAccess(int id) async {
    await _apiService.get('papers/increment-access?id=$id');
  }
}
