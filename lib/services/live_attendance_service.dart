import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import 'auth_service.dart';

class LiveAttendanceService {
  // Use centralized AppConfig for base URL
  static String get baseUrl => "${AppConfig.baseUrl}attendance"; // Fixed trailing slash issue

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('session_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> startSession({
    required int userId,
    int? subjectId, // Now optional if name is provided
    String? subjectName, // New
    String? subjectCode, // New
    required String classId,
    int semester = 1,
    required String classroomNo,
    required double lat,
    required double lng,
    int radius = 50,
    int durationMinutes = 15,
    String markingMode = 'Strict',
    String source = 'LiveModule',
  }) async {
    try {
      debugPrint("📡 LiveAttendanceService: Starting session API call...");
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/session/start'),
        headers: await _getHeaders(),
        body: json.encode({
          'user_id': userId,
          'subject_id': subjectId,
          'subject_name': subjectName,
          'subject_code': subjectCode,
          'class_id': classId,
          'semester': semester,
          'classroom_no': classroomNo,
          'latitude': lat,
          'longitude': lng,
          'radius': radius,
          'duration_minutes': durationMinutes,
          'marking_mode': markingMode,
          'source': source,
        }),
      ).timeout(const Duration(seconds: 15));
      debugPrint("📡 LiveAttendanceService: Response status: ${response.statusCode}");
      return json.decode(response.body);
    } catch (e) {
      AuthService.showErrorDialog("Live Session Error", "Failed to start attendance session");
      debugPrint("❌ LiveAttendanceService ERROR: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getTeacherContext(int userId, {int? semester}) async {
    try {
      String url = '${AppConfig.baseUrl}live-attendance/teacher/context?user_id=$userId';
      if (semester != null) url += '&semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      ).timeout(const Duration(seconds: 15));
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getTeacherActiveSession() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}live-attendance/teacher/active-session'),
        headers: await _getHeaders(),
      ).timeout(const Duration(seconds: 15));
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateLocation({
    required int sessionId,
    required double lat,
    required double lng,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/session/location'),
        headers: await _getHeaders(),
        body: json.encode({
          'session_id': sessionId,
          'latitude': lat,
          'longitude': lng,
        }),
      ).timeout(const Duration(seconds: 15));
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> endSession(int sessionId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/session/end'),
        headers: await _getHeaders(),
        body: json.encode({'session_id': sessionId}),
      ).timeout(const Duration(seconds: 15));
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> extendSession(int sessionId, int minutes) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/session/extend'),
        headers: await _getHeaders(),
        body: json.encode({
          'session_id': sessionId,
          'minutes': minutes,
        }),
      ).timeout(const Duration(seconds: 15));
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<List<dynamic>> getActiveSessions(String classId, {int? semester}) async {
    try {
      String url = '${AppConfig.baseUrl}live-attendance/active-sessions?class_id=$classId';
      if (semester != null) url += '&semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      );
      final data = json.decode(response.body);
      if (data['success'] == true) {
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> markAttendance({
    required String studentId,
    required int sessionId,
    required double lat,
    required double lng,
    required double distance,
    String status = 'Present',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/mark'),
        headers: await _getHeaders(),
        body: json.encode({
          'student_id': studentId,
          'session_id': sessionId,
          'latitude': lat,
          'longitude': lng,
          'distance': distance,
          'status': status,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<List<dynamic>> getStudentHistory(String studentId, {int? semester}) async {
    try {
      String url = '${AppConfig.baseUrl}live-attendance/student/history?student_id=$studentId';
      if (semester != null) url += '&semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      );
      final data = json.decode(response.body);
      return data['success'] == true ? (data['data'] ?? []) : [];
    } catch (e) {
      return [];
    }
  }

  Future<List<dynamic>> getTeacherHistory(int userId, {int? semester}) async {
    try {
      String url = '${AppConfig.baseUrl}live-attendance/teacher/history?user_id=$userId';
      if (semester != null) url += '&semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      );
      final data = json.decode(response.body);
      return data['success'] == true ? (data['data'] ?? []) : [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getSessionDetails(int sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}live-attendance/session/details?session_id=$sessionId'),
        headers: await _getHeaders(),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteAttendance(int sessionId, String studentId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}live-attendance/attendance/delete'),
        headers: await _getHeaders(),
        body: json.encode({
          'session_id': sessionId,
          'student_id': studentId,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
