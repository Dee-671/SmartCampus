import 'dart:convert';
import '../models/datesheet_model.dart';
import '../config/app_config.dart';
import 'smart_api_service.dart';

class DateSheetService {
  final SmartApiService _api = SmartApiService();

  Future<List<DateSheetModel>> fetchDateSheets() async {
    final response = await _api.get('datesheet/list');
    final data = json.decode(response.body);
    if (data['status'] == 'success') {
      return (data['data'] as List).map((e) => DateSheetModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<DateSheetModel?> getDetails(int id) async {
    final response = await _api.get('datesheet/details?id=$id');
    final data = json.decode(response.body);
    if (data['status'] == 'success') {
      return DateSheetModel.fromJson(data['data']);
    }
    return null;
  }

  Future<bool> createDateSheet(Map<String, dynamic> data) async {
    final response = await _api.post('datesheet/create', data);
    final responseData = json.decode(response.body);
    return responseData['status'] == 'success';
  }

  Future<bool> publish(int id, bool status) async {
    final response = await _api.post('datesheet/publish', {
      'id': id,
      'published': status ? 1 : 0,
    });
    final data = json.decode(response.body);
    return data['status'] == 'success';
  }

  Future<bool> delete(int id) async {
    final response = await _api.delete('datesheet/delete?id=$id');
    final data = json.decode(response.body);
    return data['status'] == 'success';
  }

  Future<Map<String, dynamic>> addEntry(Map<String, dynamic> entryData) async {
    final response = await _api.post('datesheet/entry/add', entryData);
    return json.decode(response.body);
  }

  Future<bool> deleteEntry(int id) async {
    final response = await _api.delete('datesheet/entry/delete?id=$id');
    final data = json.decode(response.body);
    return data['status'] == 'success';
  }

  Future<bool> updateEntry(Map<String, dynamic> entryData) async {
    final response = await _api.post('datesheet/entry/update', entryData);
    final data = json.decode(response.body);
    return data['status'] == 'success';
  }

  Future<List<dynamic>> fetchTeachers() async {
    final response = await _api.get('admin/teachers/list');
    final data = json.decode(response.body);
    return data['status'] == 'success' ? data['data'] : [];
  }

  Future<List<dynamic>> fetchSubjects() async {
    final response = await _api.get('admin/subjects/list');
    final data = json.decode(response.body);
    return data['status'] == 'success' ? data['data'] : [];
  }

  Future<List<dynamic>> fetchClasses() async {
    final response = await _api.get('admin/classes/list');
    final data = json.decode(response.body);
    return data['status'] == 'success' ? data['data'] : [];
  }

  Future<List<dynamic>> fetchLogs(int id) async {
    final response = await _api.get('datesheet/logs?id=$id');
    final data = json.decode(response.body);
    return data['status'] == 'success' ? data['data'] : [];
  }

  Future<bool> clearLogs(int id) async {
    final response = await _api.delete('datesheet/logs/clear?id=$id');
    final data = json.decode(response.body);
    return data['status'] == 'success';
  }
}
