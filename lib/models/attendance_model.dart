// lib/models/attendance_model.dart
class AttendanceData {
  final String serverTime;
  final UserProfile student;
  final OverallStats overall;
  final List<SubjectStats> subjects;

  AttendanceData({required this.serverTime, required this.student, required this.overall, required this.subjects});

  factory AttendanceData.fromJson(Map<String, dynamic> json) {
    return AttendanceData(
      serverTime: json['server_time'] ?? "Unknown",
      student: UserProfile.fromJson(json['student'] ?? {}),
      overall: OverallStats.fromJson(json['overall'] ?? {}),
      subjects: (json['subjects'] as List?)
              ?.map((i) => SubjectStats.fromJson(i))
              .toList() ??
          [],
    );
  }
}

class UserProfile {
  final String name;
  final String rollNo;
  final String className;
  final String department;

  UserProfile({required this.name, required this.rollNo, required this.className, required this.department});

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] ?? "Unknown",
      rollNo: json['roll_no'] ?? "N/A",
      className: json['class'] ?? "N/A",
      department: json['department'] ?? "N/A",
    );
  }
}

class OverallStats {
  final int total;
  final int attended;
  final int absent;
  final double percentage;

  OverallStats({required this.total, required this.attended, required this.absent, required this.percentage});

  factory OverallStats.fromJson(Map<String, dynamic> json) {
    return OverallStats(
      total: json['total'] ?? 0,
      attended: json['attended'] ?? 0,
      absent: json['absent'] ?? 0,
      // Fix: Safely parse percentage as Double or String
      percentage: double.tryParse(json['percentage']?.toString() ?? '0.0') ?? 0.0,
    );
  }
}

class SubjectStats {
  final String name;
  final String teacherName;
  final int teacherId;
  final int total;
  final int attended;
  final double percentage;
  final String? statusMessage;

  SubjectStats({
    required this.name,
    required this.teacherName,
    required this.teacherId,
    required this.total,
    required this.attended,
    required this.percentage,
    this.statusMessage,
  });

  factory SubjectStats.fromJson(Map<String, dynamic> json) {
    return SubjectStats(
      name: json['name'] ?? "Unknown",
      teacherName: json['teacher_name'] ?? "Assigned Teacher",
      teacherId: json['teacher_id'] ?? 0,
      total: json['total'] ?? 0,
      attended: json['attended'] ?? 0,
      statusMessage: json['status_message'],
      percentage: double.tryParse(json['percentage']?.toString() ?? '0.0') ?? 0.0,
    );
  }
}
