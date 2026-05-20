import 'dart:convert';
import 'smart_api_service.dart';
import '../models/timetable_model.dart';

class TimetableApiService {
  final SmartApiService _api = SmartApiService();

  Future<List<TimetableEntry>> fetchStudentTimetable({int? semester}) async {
    String endpoint = 'timetable/student';
    if (semester != null) endpoint += '?semester=$semester';
    
    final response = await _api.get(endpoint);
    final Map<String, dynamic> data = json.decode(response.body);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to load timetable.');
    }

    final List<dynamic> entries = data['data'] as List<dynamic>? ?? <dynamic>[];
    return entries
        .map((entry) => TimetableEntry.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<List<TimetableEntry>> fetchTeacherTimetable({int? semester}) async {
    String endpoint = 'timetable/teacher';
    if (semester != null) endpoint += '?semester=$semester';
    
    final response = await _api.get(endpoint);
    final Map<String, dynamic> data = json.decode(response.body);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to load timetable.');
    }

    final List<dynamic> entries = data['data'] as List<dynamic>? ?? <dynamic>[];
    return entries
        .map((entry) => TimetableEntry.fromJson(entry as Map<String, dynamic>))
        .toList();
  }
}
