import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  final url = 'http://localhost/smart_campus_new/backend/api/quiz/attempt-details?student_id=618&quiz_id=2';
  try {
    print('Fetching from $url');
    final res = await http.get(Uri.parse(url));
    print('Status Code: ${res.statusCode}');
    print('Response Body: ${res.body}');
  } catch (e) {
    print('Error: $e');
  }
}
