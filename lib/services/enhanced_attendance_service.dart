import 'dart:convert';
import 'smart_api_service.dart';

class EnhancedAttendanceService {
  final SmartApiService _api = SmartApiService();

  /**
   * Fetch attendance history for a student with optional filters
   */
  Future<List<dynamic>> getStudentHistory({
    String? studentId,
    int? semester,
    int? subjectId,
    String? startDate,
    String? endDate,
  }) async {
    String query = "";
    if (studentId != null) query += "&student_id=$studentId";
    if (semester != null) query += "&semester=$semester";
    if (subjectId != null) query += "&subject_id=$subjectId";
    if (startDate != null) query += "&start_date=$startDate";
    if (endDate != null) query += "&end_date=$endDate";

    if (query.isNotEmpty) {
      query = "?" + query.substring(1);
    }

    final response = await _api.get("attendance/student/history$query");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : [];
  }

  /**
   * Fetch all sessions created by a teacher with optional filters
   */
  Future<List<dynamic>> getTeacherSessions({String? classId, int? semester, String? subjectId, String? date}) async {
    String query = "";
    if (classId != null) query += "&class_id=$classId";
    if (semester != null) query += "&semester=$semester";
    if (subjectId != null) query += "&subject_id=$subjectId";
    if (date != null) query += "&date=$date";

    if (query.isNotEmpty) {
      query = "?" + query.substring(1);
    }

    final response = await _api.get("attendance/teacher/sessions$query");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : [];
  }

  /**
   * Get full details of a session including student list
   */
  Future<Map<String, dynamic>?> getSessionDetails(int sessionId, {String source = 'Manual'}) async {
    final response = await _api.get("attendance/session/details?session_id=$sessionId&source=$source");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : null;
  }

  /**
   * Create a new attendance session
   */
  Future<Map<String, dynamic>> createSession({
    required int subjectId,
    required String classId,
    required int semester,
    required String date,
    required String timeSlot,
    required List<Map<String, dynamic>> records,
    String sessionType = 'Regular',
    int includeInPercentage = 1,
  }) async {
    final response = await _api.post("attendance/session", {
      "subject_id": subjectId,
      "class_id": classId,
      "semester": semester,
      "date": date,
      "time_slot": timeSlot,
      "records": records,
      "session_type": sessionType,
      "include_in_percentage": includeInPercentage,
    });
    return json.decode(response.body);
  }

  /**
   * Fetch attendance global settings
   */
  Future<Map<String, dynamic>> getSettings() async {
    final response = await _api.get("attendance/settings");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : {};
  }

  /**
   * Update an attendance setting (Admin)
   */
  Future<Map<String, dynamic>> updateSettings(String key, String value) async {
    final response = await _api.post("attendance/settings/update", {
      "key": key,
      "value": value,
    });
    return json.decode(response.body);
  }

  /**
   * Update records in an existing session
   */
  Future<Map<String, dynamic>> updateSession({
    required int sessionId,
    required List<Map<String, dynamic>> records,
    String source = 'Manual',
  }) async {
    final response = await _api.post("attendance/session/update", {
      "session_id": sessionId,
      "records": records,
      "source": source,
    });
    return json.decode(response.body);
  }

  /**
   * Delete an attendance session
   */
  Future<Map<String, dynamic>> deleteSession(int sessionId, {String source = 'Manual'}) async {
    final response = await _api.post("attendance/session/delete?session_id=$sessionId&source=$source", {});
    return json.decode(response.body);
  }

  /**
   * Get analytics for a class/subject
   */
  Future<List<dynamic>> getAnalytics(String classId, int? semester, int subjectId) async {
    String query = "class_id=$classId&subject_id=$subjectId";
    if (semester != null) query += "&semester=$semester";
    final response = await _api.get("attendance/analytics?$query");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : [];
  }

  /**
   * Check if a day is a holiday
   */
  Future<Map<String, dynamic>> checkHoliday(String date) async {
    final response = await _api.get("attendance/holiday/check?date=$date");
    final data = json.decode(response.body);
    return data['success'] == true ? data['data'] : {"is_holiday": false};
  }

  /**
   * Add a holiday (Admin/Teacher)
   */
  Future<Map<String, dynamic>> addHoliday(String date, String reason) async {
    final response = await _api.post("attendance/holiday/add", {
      "date": date,
      "reason": reason,
    });
    return json.decode(response.body);
  }
}
