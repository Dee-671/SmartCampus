import 'dart:convert';
import 'package:http/http.dart' as http;

class Student {
  final String id;
  final String userId;
  final String name;
  final String rollNumber;
  final String department;
  final String classId;
  final double? marks;

  Student({
    required this.id,
    required this.userId,
    required this.name,
    required this.rollNumber,
    required this.department,
    required this.classId,
    this.marks,
  });

  Student copyWith({double? marks}) {
    return Student(
      id: this.id,
      userId: this.userId,
      name: this.name,
      rollNumber: this.rollNumber,
      department: this.department,
      classId: this.classId,
      marks: marks ?? this.marks,
    );
  }

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: (json['id'] ?? json['roll_number'] ?? json['user_id']).toString(),
      userId: (json['user_id'] ?? json['id']).toString(),
      name: json['name'] ?? 'Unknown',
      rollNumber: (json['roll_number'] ?? json['roll_no'] ?? '').toString(),
      department: json['department'] ?? json['course'] ?? '',
      classId: json['class_id'] ?? json['class'] ?? 'N/A',
      marks: json['marks'] != null ? double.tryParse(json['marks'].toString()) : null,
    );
  }
}

void main() async {
  try {
    final String baseUrl = "http://localhost/smart_campus/api/";
    final String token = "27df5fede4c68fbcd11eb6973896d55e73920a19df06c3285af51d974359c091";
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
    
    // 1. Fetch Students
    print("Fetching students from API...");
    final studentsRes = await http.get(
      Uri.parse("${baseUrl}students/teacher?class_id=MCA(FYIP)&semester=6"),
      headers: headers,
    );
    print("Students Raw Response: ${studentsRes.body}");
    
    final studentsData = json.decode(studentsRes.body);
    final List<dynamic> allStudents = studentsData['data'] is List ? studentsData['data'] : [];
    
    List<Student> students = allStudents
        .map((s) => Student.fromJson(s))
        .toList();

    print("Parsed Students: ${students.length}");
    for (var s in students) {
      print(" - Student: ${s.name}, Roll: ${s.rollNumber}, Init Marks: ${s.marks}");
    }

    // 2. Fetch Submissions
    print("\nFetching submissions from API for assignment id 3...");
    final marksRes = await http.get(
      Uri.parse("${baseUrl}teachers/marks/details?id=3"),
      headers: headers,
    );
    print("Submissions Raw Response: ${marksRes.body}");

    final marksData = json.decode(marksRes.body);
    if (marksData['status'] == 'success') {
      final List<dynamic> existingMarks = marksData['data'];
      for (var sIdx = 0; sIdx < students.length; sIdx++) {
        final student = students[sIdx];
        final markRecord = existingMarks.firstWhere(
          (m) => m['student_id'].toString().contains(student.rollNumber),
          orElse: () => null
        );
        print("Matching Student: ${student.name} (${student.rollNumber}) with records...");
        if (markRecord != null) {
          students[sIdx] = student.copyWith(marks: double.tryParse(markRecord['marks_obtained'].toString()));
          print(" -> MATCHED: ${students[sIdx].marks}");
        } else {
          print(" -> NOT MATCHED");
        }
      }
    } else {
      print("Error: status is not success");
    }

    print("\nFinal Students Marks:");
    for (var s in students) {
      print(" - ${s.name}: ${s.marks}");
    }
  } catch (e) {
    print("Exception: $e");
  }
}
