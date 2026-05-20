import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/date_sheet_model.dart';

class DateSheetService {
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

  Future<List<DateSheet>> fetchDateSheets({int? semester}) async {
    try {
      String url = '${baseUrl}datesheet/list';
      if (semester != null) {
        url += '?semester=$semester';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: await _getHeaders(),
      ).timeout(const Duration(seconds: 10));

      // Debug Logging (requested by user)
      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final list = (decoded['data'] as List).map((x) => DateSheet.fromJson(x)).toList();
        
        // Save to Cache
        _saveToCache('datesheet_list', response.body);
        
        return list;
      }
      throw Exception('Failed to load date sheets: Status ${response.statusCode}');
    } catch (e) {
      print("Connection Error: $e");
      
      // If it's a 401 Unauthorized, don't use cache, rethrow so UI can handle it
      if (e.toString().contains('401')) {
        await clearCache();
        rethrow;
      }

      // Try to load from cache on other failures (like network down)
      final cached = await _getFromCache('datesheet_list');
      if (cached != null) {
        final decoded = json.decode(cached);
        return (decoded['data'] as List).map((x) => DateSheet.fromJson(x)).toList();
      }
      rethrow;
    }
  }

  Future<void> _saveToCache(String key, String data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, data);
  }

  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('datesheet_'));
    for (var k in keys) {
      await prefs.remove(k);
    }
  }

  Future<String?> _getFromCache(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<DateSheet> fetchDateSheetDetails(int id) async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}datesheet/details?id=$id'),
        headers: await _getHeaders(),
      ).timeout(const Duration(seconds: 10));

      print("Status Code: ${response.statusCode}");
      print("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        _saveToCache('datesheet_details_$id', response.body);
        return DateSheet.fromJson(decoded['data']);
      }
      throw Exception('Failed to load date sheet details: ${response.statusCode}');
    } catch (e) {
      print("Connection Error: $e");
      final cached = await _getFromCache('datesheet_details_$id');
      if (cached != null) {
        final decoded = json.decode(cached);
        return DateSheet.fromJson(decoded['data']);
      }
      rethrow;
    }
  }

  Future<int> createDateSheet(DateSheet ds) async {
    await clearCache();
    final response = await http.post(
      Uri.parse('${baseUrl}datesheet/create'),
      headers: await _getHeaders(),
      body: json.encode({
        'class_id': ds.classId,
        'course': ds.course,
        'semester': ds.semester,
        'year': ds.year,
        'exam_type': ds.examType,
      }),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      // Backend returns ID as string, parse it to int for type consistency
      return int.parse(decoded['data']['id'].toString());
    }
    throw Exception(json.decode(response.body)['message'] ?? 'Failed to create date sheet');
  }

  Future<Map<String, dynamic>> addEntry(DateSheetEntry entry) async {
    final response = await http.post(
      Uri.parse('${baseUrl}datesheet/entry/add'),
      headers: await _getHeaders(),
      body: json.encode(entry.toJson()..addAll({'date_sheet_id': entry.dateSheetId})),
    );

    final decoded = json.decode(response.body);
    if (response.statusCode == 200) {
      return {"success": true, "entry_id": decoded['data']['entry_id'], "warning": decoded['data']['warning']};
    } else if (response.statusCode == 409) {
      return {"success": false, "message": decoded['message'], "is_clash": true};
    }
    throw Exception(decoded['message'] ?? 'Failed to add entry');
  }

  Future<bool> updateEntry(DateSheetEntry entry) async {
    final response = await http.post(
      Uri.parse('${baseUrl}datesheet/entry/update'),
      headers: await _getHeaders(),
      body: json.encode(entry.toJson()..addAll({'date_sheet_id': entry.dateSheetId})),
    );

    if (response.statusCode == 200) return true;
    final decoded = json.decode(response.body);
    throw Exception(decoded['message'] ?? 'Failed to update entry');
  }

  Future<bool> deleteEntry(int entryId) async {
    final response = await http.delete(
      Uri.parse('${baseUrl}datesheet/entry/delete?id=$entryId'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) return true;
    throw Exception('Failed to delete entry');
  }

  Future<bool> togglePublish(int id, bool status) async {
    await clearCache();
    final response = await http.post(
      Uri.parse('${baseUrl}datesheet/publish'),
      headers: await _getHeaders(),
      body: json.encode({'id': id, 'published': status ? 1 : 0}),
    );

    if (response.statusCode == 200) return true;
    throw Exception('Failed to update publish status');
  }

  Future<List<DateSheetAuditLog>> fetchLogs(int id) async {
    final response = await http.get(
      Uri.parse('${baseUrl}datesheet/logs?id=$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      return (decoded['data'] as List).map((x) => DateSheetAuditLog.fromJson(x)).toList();
    }
    throw Exception('Failed to load logs');
  }

  Future<bool> deleteDateSheet(int id) async {
    final response = await http.delete(
      Uri.parse('${baseUrl}datesheet/delete?id=$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) return true;
    final decoded = json.decode(response.body);
    throw Exception(decoded['message'] ?? 'Failed to delete date sheet');
  }

  Future<Map<String, dynamic>> forceRepair() async {
    final response = await http.get(
      Uri.parse('${baseUrl}datesheet/repair'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    throw Exception('Repair failed: ${response.statusCode}');
  }
}
