import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../models/attendance_model.dart';
import '../models/note_model.dart';
import 'auth_service.dart';
class ApiService {
  // Use AppConfig for consistent URLs
  String get baseUrl => AppConfig.baseUrl;

  // Fetches comprehensive attendance data (Overall + Subjects)
  Future<AttendanceData> fetchAttendanceData(int studentId, {int? semester}) async {
    if (studentId <= 0) {
      throw Exception("Invalid Student ID. Please log in again.");
    }

    try {
      final headers = await _getHeaders();
      String url = '${baseUrl}attendance/student/summary?student_id=$studentId';
      if (semester != null) url += '&semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      ).timeout(const Duration(seconds: 15));

      final String body = _sanitizeResponse(response.body);
      
      if (response.statusCode == 200) {
        try {
          final decoded = json.decode(body);
          // Correctly extract the 'data' object from the response
          return AttendanceData.fromJson(decoded['data'] ?? {});
        } catch (e) {
          throw Exception('Data Parsing Error: $e\nResponse snippet: ${body.take(100)}');
        }
      } else if (response.statusCode == 401) {
        // Handle Session Expiry
        await AuthService.logout();
        throw Exception("Session Expired. Please login again.");
      } else {
        // Try to extract error message from JSON if possible
        try {
          final errorData = json.decode(body);
          final msg = errorData['message'] ?? 'Server Error: ${response.statusCode}';
          _handleError("Server Error", msg);
          throw Exception(msg);
        } catch (_) {
          _handleError("Server Error", "Status: ${response.statusCode}");
          throw Exception('Server Error: ${response.statusCode}\nResponse snippet: ${body.take(100)}');
        }
      }
    } catch (e) {
      _handleError("Attendance Error", e.toString());
      if (e is Exception) rethrow;
      throw Exception('Network error: $e');
    }
  }

  // Fetches summary for the Student Dashboard
  Future<Map<String, dynamic>> fetchStudentDashboardSummary(String studentId) async {
    try {
      final rootUrl = AppConfig.baseUrl.replaceAll('/api/', '/');
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}students/profile?student_id=$studentId'),
        headers: await _getHeaders(),
      ).timeout(const Duration(seconds: 15));

      final body = response.body;
      if (response.statusCode == 200) {
        try {
          final data = json.decode(body);
          if (data['success'] == true) {
            return data['data'];
          }
          throw Exception(data['message'] ?? 'Unknown Error');
        } catch (e) {
          final preview = body.length > 50 ? "${body.substring(0, 50)}..." : body;
          throw Exception('Data Parsing Error: $e\nResponse snippet: $preview');
        }
      }
      _handleError("Server Error", "Status: ${response.statusCode}");
      throw Exception('Server Error: ${response.statusCode}');
    } catch (e) {
      _handleError("Dashboard Error", e.toString());
      if (e is Exception) rethrow;
      throw Exception('Dynamic Data Error: $e');
    }
  }

  Future<Map<String, dynamic>> markAttendance({
    required int studentId,
    required int sessionId,
    required double lat,
    required double lng,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${baseUrl}live-attendance/mark'),
        headers: await _getHeaders(),
        body: json.encode({
          'student_id': studentId,
          'session_id': sessionId,
          'latitude': lat,
          'longitude': lng,
        }),
      ).timeout(const Duration(seconds: 15));
      final body = response.body;
      try {
        final decoded = json.decode(body);
        return {
          "success": decoded['success'] ?? (response.statusCode == 200),
          "message": decoded['message'] ?? (response.statusCode == 200 ? "Success" : "Failed")
        };
      } catch (e) {
        return {"success": false, "message": "Parsing Error: ${body.take(50)}"};
      }
    } catch (e) {
      return {"success": false, "message": "Network error: $e"};
    }
  }

  Future<List<dynamic>> fetchActiveSessions(String classId) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}live-attendance/active-sessions?class_id=$classId'),
        headers: await _getHeaders(),
      );
      final body = _sanitizeResponse(response.body);
      if (response.statusCode == 200) {
        final data = json.decode(body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      debugPrint("ApiService Error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> fetchSingleActiveSession(String classId) async {
    try {
      // Use the specified single active session endpoint
      final response = await http.get(
        Uri.parse('${baseUrl}live-attendance/session?class_id=$classId'),
        headers: await _getHeaders(),
      );
      if (response.statusCode == 200) {
        return json.decode(_sanitizeResponse(response.body));
      }
      _handleError("Server Error", "Status: ${response.statusCode}");
      return {"status": false, "message": "Server error"};
    } catch (e) {
      _handleError("Connection Error", e.toString());
      debugPrint("ApiService Error: $e");
      return {"status": false, "message": "Connection error"};
    }
  }

  void _handleError(String title, String message) {
    AuthService.showErrorDialog(title, message);
  }
}

class NotesApiService {
  // Pointing to the API base for upload folder access
  String get rootUrl => AppConfig.baseUrl;

  Future<List<NoteModel>> fetchNotes({String? classId}) async {
    try {
      String url = '${AppConfig.baseUrl}notes/list';
      if (classId != null && classId.isNotEmpty) {
        url += '?class_id=$classId';
      }
      
      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      );
      final body = _sanitizeResponse(response.body);
      
      if (response.statusCode == 200) {
        try {
          final Map<String, dynamic> data = json.decode(body);
          final List<dynamic> notesList = data['data'] is List ? data['data'] : [];
          return notesList
              .map((note) => NoteModel.fromJson(note))
              .toList();
        } catch (e) {
          throw Exception('Data Parsing Error: $e\nResponse snippet: ${body.take(100)}');
        }
      }
      _handleError("Server Error", "Status: ${response.statusCode}");
      throw Exception('Server Error: ${response.statusCode}\nResponse snippet: ${body.take(100)}');
    } catch (e) {
      _handleError("Notes Error", e.toString());
      if (e is Exception) rethrow;
      throw Exception('Failed to load notes: $e');
    }
  }

  Future<String> uploadNote({
    required String type,
    required String title,
    required String content,
    required String classId,
    required String subjectId,
    required File file,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.baseUrl}notes/upload'),
      );
      // Auth Header
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('session_token') ?? '';
      request.headers['Authorization'] = 'Bearer $token';

      request.fields..addAll({
        'type': type,
        'title': title,
        'content': content,
        'class_id': classId,
        'subject_id': subjectId,
      });
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
      
      var response = await request.send();
      var responseDataBody = await response.stream.bytesToString();
      
      try {
        final decoded = json.decode(responseDataBody);
        if (response.statusCode == 200 || response.statusCode == 201) {
          return 'success';
        }
        return decoded['message'] ?? 'Failed with status ${response.statusCode}';
      } catch (e) {
        return 'Server Error: ${responseDataBody.take(100)}';
      }
    } catch (e) {
      _handleError("Upload Error", "Failed to upload file: $e");
      return 'Error: $e';
    }
  }

  Future<bool> deleteNote(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString("studentId") ?? "0";
      
      final response = await http.delete(
        Uri.parse('${AppConfig.baseUrl}notes?id=$id&user_id=$userId'),
        headers: await _getHeaders(),
      );
      final data = json.decode(response.body);
      return data['success'] == true;
    } catch (e) {
      return false;
    }
  }

  Future<String> replaceNote({
    required int noteId,
    required File file,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.baseUrl}notes/replace'),
      );
      
      final headers = await _getHeaders();
      headers.remove('Content-Type');
      request.headers.addAll(headers);

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString("studentId") ?? "0";
      
      request.fields['note_id'] = noteId.toString();
      request.fields['user_id'] = userId;
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      final decoded = json.decode(response.body);
      
      if (response.statusCode == 200 && decoded['success'] == true) {
        return 'success';
      }
      _handleError("Replace Error", decoded['message'] ?? 'Replacement failed');
      return decoded['message'] ?? 'Replacement failed';
    } catch (e) {
      _handleError("Connection Error", "Failed to reach server");
      return 'Error: $e';
    }
  }

  void _handleError(String title, String message) {
    AuthService.showErrorDialog(title, message);
  }
}

extension StringExtension on String {
  String take(int n) => length > n ? "${substring(0, n)}..." : this;
}

String _sanitizeResponse(String body) {
  // Remove UTF-8 BOM if present
  if (body.startsWith('\uFEFF')) {
    body = body.substring(1);
  }
  
  // Remove everything before the first '{' or '[' (strips PHP warnings/HTML)
  int firstBrace = body.indexOf('{');
  int firstBracket = body.indexOf('[');
  int start = -1;
  
  if (firstBrace != -1 && firstBracket != -1) {
    start = firstBrace < firstBracket ? firstBrace : firstBracket;
  } else if (firstBrace != -1) {
    start = firstBrace;
  } else if (firstBracket != -1) {
    start = firstBracket;
  }
  
  if (start != -1) {
    // Also remove everything after the last '}' or ']'
    int lastBrace = body.lastIndexOf('}');
    int lastBracket = body.lastIndexOf(']');
    int end = -1;
    
    if (lastBrace != -1 && lastBracket != -1) {
      end = lastBrace > lastBracket ? lastBrace : lastBracket;
    } else if (lastBrace != -1) {
      end = lastBrace;
    } else if (lastBracket != -1) {
      end = lastBracket;
    }
    
    if (end != -1 && end > start) {
      return body.substring(start, end + 1);
    }
  }
  
  return body.trim();
}

Future<Map<String, String>> _getHeaders() async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('session_token') ?? '';
  
  if (token.isEmpty) {
    // If the token is missing locally, we shouldn't even try the request
    AuthService.logout();
    throw Exception("Authentication token missing. Please log in.");
  }

  return {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };
}

