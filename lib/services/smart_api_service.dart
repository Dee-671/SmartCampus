import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import '../models/note_model.dart';

class SmartApiService {
  static final SmartApiService _instance = SmartApiService._internal();
  factory SmartApiService() => _instance;
  SmartApiService._internal();

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('session_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> get(String endpoint) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}$endpoint");
      final headers = await _getHeaders();
      final response = await http.get(url, headers: headers).timeout(
        const Duration(seconds: 15),
      );
      _logResponse(response, endpoint);
      return _handleResponse(response);
    } on TimeoutException catch (_) {
      throw Exception("Connection timed out. Please check your internet.");
    } on SocketException catch (_) {
      throw Exception("No internet connection or server unreachable.");
    } catch (e) {
      throw Exception("Request failed: $e");
    }
  }

  Future<http.Response> post(String endpoint, dynamic body) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}$endpoint");
      final headers = await _getHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));
      _logResponse(response, endpoint);
      return _handleResponse(response);
    } on TimeoutException catch (_) {
      throw Exception("Connection timed out. Please try again.");
    } on SocketException catch (_) {
      throw Exception("Server unavailable. Check your connection.");
    } catch (e) {
      throw Exception("Submission failed: $e");
    }
  }

  Future<http.Response> put(String endpoint, dynamic body) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}$endpoint");
      final headers = await _getHeaders();
      final response = await http.put(
        url,
        headers: headers,
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));
      _logResponse(response, endpoint);
      return _handleResponse(response);
    } on TimeoutException catch (_) {
      throw Exception("Connection timed out.");
    } catch (e) {
      throw Exception("Update failed: $e");
    }
  }

  Future<http.Response> delete(String endpoint, {dynamic body}) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}$endpoint");
      final headers = await _getHeaders();
      final response = await http.delete(
        url,
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 15));
      _logResponse(response, endpoint);
      return _handleResponse(response);
    } catch (e) {
      throw Exception("Deletion failed: $e");
    }
  }

  // Student Management Methods
  Future<List<dynamic>> getTeacherStudents({String? classId, String? subjectId, int? semester}) async {
    final prefs = await SharedPreferences.getInstance();
    final String userId = prefs.getString("studentId") ?? "0";
    
    String query = "user_id=$userId";
    if (classId != null) query += "&class_id=$classId";
    if (subjectId != null) query += "&subject_id=$subjectId";
    if (semester != null) query += "&semester=$semester";
    
    final endpoint = "students/teacher?$query";
    final response = await get(endpoint);
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : [];
  }

  Future<List<dynamic>> searchStudents(String query) async {
    final response = await get('students/search?query=$query');
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : [];
  }

  Future<bool> updateStudent(Map<String, dynamic> data) async {
    // data should contain roll_number, name, department, class_id, and user_id
    final response = await post('students/update', data);
    final decoded = json.decode(response.body);
    return decoded['success'] == true;
  }

  Future<bool> deleteStudent(String rollNo) async {
    final response = await post('students/delete', {'roll_number': rollNo});
    final decoded = json.decode(response.body);
    return decoded['success'] == true;
  }

  Future<bool> uploadNote({
    required String title,
    required String filePath,
    required String classId,
    required String subjectId,
    int? semester,
    String? content,
  }) async {
    final response = await uploadNoteWithResponse(
      title: title, 
      filePath: filePath, 
      classId: classId, 
      subjectId: subjectId, 
      semester: semester,
      content: content
    );
    final decoded = json.decode(response.body);
    return response.statusCode >= 200 && response.statusCode < 300 && decoded['success'] == true;
  }

  Future<http.Response> uploadNoteWithResponse({
    required String title,
    required String filePath,
    required String classId,
    required String subjectId,
    int? semester,
    String? content,
  }) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}notes/upload");
      final request = http.MultipartRequest('POST', url);
      
      final headers = await _getHeaders();
      headers.remove('Content-Type'); 
      request.headers.addAll(headers);

      final prefs = await SharedPreferences.getInstance();
      final String userId = prefs.getString("studentId") ?? "0";
      
      request.fields['user_id'] = userId;
      request.fields['title'] = title;
      request.fields['class_id'] = classId;
      request.fields['subject_id'] = subjectId;
      if (semester != null) request.fields['semester'] = semester.toString();
      if (content != null) request.fields['content'] = content;
      request.fields['type'] = filePath.split('.').last.toUpperCase();

      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      return await http.Response.fromStream(streamedResponse);
    } catch (e) {
      throw Exception("Network or File error: $e");
    }
  }

  Future<bool> deleteNote(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final String userId = prefs.getString("studentId") ?? "0";
    final response = await delete("notes?id=$id&user_id=$userId");
    final data = json.decode(response.body);
    return data['success'] == true;
  }

  Future<String> replaceNote({
    required int noteId,
    required File file,
  }) async {
    try {
      final url = Uri.parse("${AppConfig.baseUrl}notes/replace");
      final request = http.MultipartRequest('POST', url);
      
      final headers = await _getHeaders();
      headers.remove('Content-Type'); 
      request.headers.addAll(headers);

      final prefs = await SharedPreferences.getInstance();
      final String userId = prefs.getString("studentId") ?? "0";
      
      request.fields['note_id'] = noteId.toString();
      request.fields['user_id'] = userId;
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);
      final decoded = json.decode(response.body);
      
      if (response.statusCode == 200 && decoded['success'] == true) {
        return 'success';
      }
      return decoded['message'] ?? 'Replacement failed';
    } catch (e) {
      return 'Error: $e';
    }
  }

  Future<List<NoteModel>> fetchNotes({String? classId, String? subjectId, int? semester}) async {
    final prefs = await SharedPreferences.getInstance();
    final String userId = prefs.getString("studentId") ?? "0";
    
    String endpoint = "notes/list?user_id=$userId";
    if (classId != null) endpoint += "&class_id=$classId";
    if (subjectId != null) endpoint += "&subject_id=$subjectId";
    if (semester != null) endpoint += "&semester=$semester";
    
    final response = await get(endpoint);
    final data = json.decode(response.body);
    
    if (data['data'] != null) {
      final List<dynamic> list = data['data'];
      return list.map((json) => NoteModel.fromJson(json)).toList();
    }
    return [];
  }

  Future<bool> toggleNotePin(int noteId) async {
    final prefs = await SharedPreferences.getInstance();
    final String userId = prefs.getString("studentId") ?? "0";
    
    try {
      final response = await post("notes/toggle-pin", {
        "user_id": userId,
        "note_id": noteId
      });
      final decoded = json.decode(response.body);
      return decoded['success'] == true;
    } catch (e) {
      return false;
    }
  }

  Future<List<dynamic>> fetchStudentSubjects(String classId, {int? semester}) async {
    try {
      String endpoint = "notes/student-subjects?class_id=$classId";
      if (semester != null) endpoint += "&semester=$semester";
      
      final response = await get(endpoint);
      final decoded = json.decode(response.body);
      if (decoded['success'] == true) {
        return decoded['data'];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  void _logResponse(http.Response response, String endpoint) {
    print("----------------------------------------");
    print("API CALL: $endpoint");
    print("STATUS CODE: ${response.statusCode}");
    print("RAW BODY: ${response.body}");
    print("----------------------------------------");
  }

  http.Response _handleResponse(http.Response response) {
    if (response.body.isNotEmpty) {
      try {
        final decoded = json.decode(response.body);
        // If server says it was a repair, don't logout, just tell the user to try again
        if (decoded is Map<String, dynamic> && decoded['needs_retry'] == true) {
          return response; 
        }
      } catch (e) {}
    }

    if (response.statusCode == 401) {
      AuthService.logout();
      return response;
    }

    if (response.body.isEmpty) {
      throw Exception("Empty response from server (Code: ${response.statusCode})");
    }

    try {
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == false) {
        print("API Error: ${decoded['message']}");
      }
    } catch (e) {
      throw Exception("Invalid JSON format from server (Code: ${response.statusCode})");
    }

    return response;
  }
}
