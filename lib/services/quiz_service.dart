import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/quiz_models.dart';
import 'auth_service.dart';

class QuizService {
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

  // Teacher: Create a quiz
  Future<Map<String, dynamic>> createQuiz(Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/create'),
        headers: headers,
        body: json.encode(data),
      );
      
      Map<String, dynamic> decoded;
      try {
        decoded = json.decode(response.body);
      } catch (e) {
        return {
          'success': false, 
          'message': 'Server returned invalid data. Status: ${response.statusCode}'
        };
      }

      if (response.statusCode == 200) {
        return {'success': true, ...decoded};
      } else {
        return {
          'success': false, 
          'message': decoded['message'] ?? 'Server error (${response.statusCode})'
        };
      }
    } catch (e) {
      AuthService.showErrorDialog("Quiz Creation Error", e.toString());
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  // List all available quizzes (Role-based backend)
  Future<List<Quiz>> fetchQuizzes({int? semester}) async {
    try {
      final headers = await _getHeaders();
      String url = '${baseUrl}quiz/available';
      if (semester != null) url += '?semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return (decoded['data'] as List).map((q) => Quiz.fromJson(q)).toList();
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Get full quiz details (questions + options)
  Future<Map<String, dynamic>> fetchQuizDetails(int quizId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('${baseUrl}quiz/details?quiz_id=$quizId'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        }
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // Student: Start attempt (Atomic & Secure)
  Future<Map<String, dynamic>> startAttempt(int quizId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/start'),
        headers: headers,
        body: json.encode({'quiz_id': quizId}),
      );
      
      final decoded = json.decode(response.body);
      if (response.statusCode == 200 && decoded['success'] == true) {
        return {
          'success': true,
          'attempt_id': int.tryParse(decoded['data']['attempt_id'].toString()) ?? 0,
        };
      } else {
        return {
          'success': false,
          'message': decoded['message'] ?? 'Failed to start attempt',
        };
      }
    } catch (e) {
      AuthService.showErrorDialog("Connection Error", "Failed to start quiz attempt");
      return {
        'success': false,
        'message': 'Network error: ${e.toString()}',
      };
    }
  }

  // Student: Submit attempt
  Future<QuizAttemptResult?> submitAttempt(int attemptId, List<Map<String, dynamic>> answers) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/submit'),
        headers: headers,
        body: json.encode({
          'attempt_id': attemptId,
          'answers': answers,
        }),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return QuizAttemptResult.fromJson(decoded['data']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Student: Fetch history
  Future<List<QuizHistoryItem>> fetchHistory({int? semester}) async {
    try {
      final headers = await _getHeaders();
      String url = '${baseUrl}quiz/results';
      if (semester != null) url += '?semester=$semester';
      
      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return (decoded['data'] as List).map((h) => QuizHistoryItem.fromJson(h)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Teacher: Update auto-gen settings
  Future<bool> updateSettings(int subjectId, String classId, bool allowAuto) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/settings'),
        headers: headers,
        body: json.encode({
          'subject_id': subjectId,
          'class_id': classId,
          'allow_auto_gen': allowAuto ? 1 : 0,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Teacher: Trigger auto-gen
  Future<bool> triggerAutoGen(int subjectId, String classId, {int? semester}) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/auto-generate'),
        headers: headers,
        body: json.encode({
          'subject_id': subjectId,
          'class_id': classId,
          'semester': semester,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteQuiz(int quizId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('${baseUrl}quiz/delete?id=$quizId'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateQuiz(int quizId, Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/update'),
        headers: headers,
        body: json.encode({'id': quizId, ...data}),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  // Teacher: Bulk upload to bank
  Future<Map<String, dynamic>> uploadBank(int subjectId, String filePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('session_token') ?? '';
      
      final request = http.MultipartRequest('POST', Uri.parse('${baseUrl}quiz/upload-bank'));
      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      
      request.fields['subject_id'] = subjectId.toString();
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return json.decode(response.body);
    } catch (e) {
      AuthService.showErrorDialog("Upload Error", "Failed to upload quiz bank");
      return {'status': 'error', 'message': e.toString()};
    }
  }

  // Teacher: Fetch quiz analytics (student list + scores)
  Future<Map<String, dynamic>> fetchAnalytics(int quizId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('${baseUrl}quiz/analytics?quiz_id=$quizId'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        }
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // Teacher: Fetch detailed attempt (questions + student answers)
  Future<Map<String, dynamic>> fetchAttemptDetails(String studentId, int quizId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('${baseUrl}quiz/attempt-details?student_id=$studentId&quiz_id=$quizId'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        }
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // Teacher: Update a specific question and its options
  Future<bool> updateQuestion(int questionId, Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/update-question'),
        headers: headers,
        body: json.encode({'id': questionId, ...data}),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Teacher: Fetch bank statistics (counts per subject/topic)
  Future<List<dynamic>> fetchBankStatistics() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('${baseUrl}quiz/bank-statistics'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Teacher: Fetch questions for a specific topic
  Future<List<dynamic>> fetchBankQuestions(int subjectId, String topic) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('${baseUrl}quiz/bank-questions?subject_id=$subjectId&topic=${Uri.encodeComponent(topic)}'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['success'] == true) {
          return decoded['data'];
        }
        throw Exception(decoded['message'] ?? 'Failed to fetch questions');
      }
      throw Exception('Server error: ${response.statusCode}');
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> updateBankQuestion(int id, Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('${baseUrl}quiz/bank-question/update'),
        headers: headers,
        body: json.encode({'id': id, ...data}),
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['success'] == true;
      }
      throw Exception('Server Error: ${response.statusCode}\nBody: ${response.body}');
    } catch (e) {
      rethrow;
    }
  }

  // Teacher: Delete a bank question
  Future<bool> deleteBankQuestion(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('${baseUrl}quiz/bank-question/delete?id=$id'),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return decoded['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
