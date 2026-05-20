import 'dart:convert';
import 'smart_api_service.dart';
import '../models/announcement_model.dart';

class AnnouncementService {
  final SmartApiService _apiService = SmartApiService();

  Future<List<AnnouncementModel>> fetchAnnouncements({int? semester}) async {
    try {
      String endpoint = 'announcements/list';
      if (semester != null) endpoint += '?semester=$semester';
      final response = await _apiService.get(endpoint);
      final data = json.decode(response.body);
      
      if (data is Map && data['success'] == true && data['data'] != null) {
        return (data['data'] as List)
            .map((json) => AnnouncementModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      print("Error fetching announcements: $e");
      return [];
    }
  }

  Future<bool> createAnnouncement(Map<String, dynamic> data) async {
    final res = await createAnnouncementWithResponse(data);
    return res['success'] == true;
  }

  Future<Map<String, dynamic>> createAnnouncementWithResponse(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('announcements/create', data);
      
      // SmartApiService._handleResponse already validates if body is empty or malformed JSON
      return json.decode(response.body);
    } catch (e) {
      print("Error creating announcement: $e");
      String errorMsg = e.toString().contains('Exception: ') ? e.toString().split('Exception: ').last : e.toString();
      return {'success': false, 'message': errorMsg};
    }
  }

  Future<bool> markAsRead(int announcementId) async {
    try {
      final response = await _apiService.post('announcements/mark-read', {
        'announcement_id': announcementId
      });
      final decoded = json.decode(response.body);
      return decoded['success'] == true;
    } catch (e) {
      print("Error marking read: $e");
      return false;
    }
  }

  Future<bool> deleteAnnouncement(int id) async {
    try {
      final response = await _apiService.delete('announcements?id=$id');
      final decoded = json.decode(response.body);
      return decoded['success'] == true;
    } catch (e) {
      print("Error deleting: $e");
      return false;
    }
  }

  Future<List<dynamic>> fetchTimetableSlots() async {
    try {
      final response = await _apiService.get('timetable/teacher');
      final decoded = json.decode(response.body);
      if (decoded is Map && decoded['success'] == true && decoded['data'] != null) {
        return decoded['data'];
      }
      return [];
    } catch (e) {
      print("Error fetching slots: $e");
      return [];
    }
  }

  Future<List<dynamic>> fetchTeacherClasses() async {
    try {
      final response = await _apiService.get('live-attendance/teacher/context');
      final decoded = json.decode(response.body);
      
      List? assignments;
      if (decoded is Map && decoded.containsKey('data')) {
        assignments = decoded['data'] is List ? decoded['data'] : null;
      } else if (decoded is List) {
        assignments = decoded;
      }

      if (assignments != null) {
        return assignments.map((e) => e['class_id']).toSet().toList();
      }
      return [];
    } catch (e) {
      print("Error fetching teacher classes: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> fetchAudienceContext() async {
    try {
      final response = await _apiService.get('announcements/audience-context');
      final decoded = json.decode(response.body);
      if (decoded is Map && decoded['success'] == true && decoded['data'] != null) {
        return decoded['data'];
      }
      return {'classes': [], 'slots': []};
    } catch (e) {
      print("Error fetching audience context: $e");
      return {'classes': [], 'slots': []};
    }
  }
}
