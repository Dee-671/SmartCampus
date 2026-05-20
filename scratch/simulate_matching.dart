import 'dart:convert';

void main() {
  // 1. Simulating students list from API
  final String studentsJson = '{"success":true,"status":"success","message":"Operation successful","data":[{"student_id":"618","id":"618","name":"Deepti","roll_number":"618","class_id":"MCA(FYIP)","department":"CSE"},{"student_id":"601","id":"601","name":"Simran","roll_number":"601","class_id":"MCA(FYIP)","department":"CSE"}]}';
  final studentsData = json.decode(studentsJson);
  final List<dynamic> allStudents = studentsData['data'];
  
  // 2. Simulating submissions details from API
  final String submissionsJson = '{"status":"success","data":[{"id":6,"assignment_id":3,"student_id":"618","status":"Submitted","marks_obtained":85,"feedback":"","submitted_at":"2026-05-20 03:13:23","student_name":"Deepti"},{"id":7,"assignment_id":3,"student_id":"601","status":"Submitted","marks_obtained":80,"feedback":"","submitted_at":"2026-05-20 03:13:23","student_name":"Simran"}]}';
  final marksData = json.decode(submissionsJson);
  final List<dynamic> existingMarks = marksData['data'];

  print("Existing Marks: $existingMarks");

  for (var s in allStudents) {
    final String rollNumber = (s['roll_number'] ?? s['roll_no'] ?? '').toString();
    final String name = s['name'];
    print("Student Name: $name, Roll Number: $rollNumber");

    final markRecord = existingMarks.firstWhere(
      (m) => m['student_id'].toString().contains(rollNumber),
      orElse: () => null
    );

    if (markRecord != null) {
      final double? parsedMark = double.tryParse(markRecord['marks_obtained'].toString());
      print(" -> Matched! Marks Obtained: $parsedMark");
    } else {
      print(" -> NOT MATCHED!");
    }
  }
}
