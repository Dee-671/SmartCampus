import 'dart:async';
import '../models/student_model.dart';
import '../models/teacher_model.dart';

class MockApiService {
  // Simulate network delay
  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 800));

  Future<Teacher> getTeacherProfile() async {
    await _delay();
    return Teacher.mock();
  }

  Future<List<Student>> getStudents() async {
    await _delay();
    return Student.mockList();
  }

  Future<bool> saveAttendance({
    required String subject,
    required DateTime date,
    required List<Student> students,
    required double lat,
    required double lng,
  }) async {
    await _delay();
    // Logic to send to backend would go here
    print("Attendance saved for $subject on $date at $lat, $lng");
    return true;
  }

  Future<bool> uploadNote({
    required String title,
    required String filePath,
    required String subject,
  }) async {
    await _delay();
    print("Note uploaded: $title for $subject. Path: $filePath");
    return true;
  }

  Future<bool> saveMarks({
    required String subject,
    required List<Student> students,
  }) async {
    await _delay();
    print("Marks saved for $subject");
    return true;
  }
}
