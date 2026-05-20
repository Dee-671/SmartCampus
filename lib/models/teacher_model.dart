class Teacher {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String profilePic;
  final String department;
  final String role;
  final String? teacherDbId;
  final String? assignments;
  final List<String> assignmentIds;

  Teacher({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.profilePic,
    required this.department,
    required this.role,
    this.teacherDbId,
    this.assignments,
    this.assignmentIds = const [],
  });

  factory Teacher.fromJson(Map<String, dynamic> json) {
    return Teacher(
      id: (json['id'] ?? json['teacher_id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      name: json['name'] ?? 'Unknown',
      email: json['email'] ?? '',
      profilePic: json['profile_pic'] ?? "https://ui-avatars.com/api/?name=${Uri.encodeComponent(json['name'] ?? 'T')}&background=random&color=fff",
      department: json['department'] ?? 'General',
      role: json['role'] ?? 'Teacher',
      teacherDbId: json['teacher_db_id']?.toString(),
      assignments: json['assignments'],
      assignmentIds: json['assignment_ids'] != null 
          ? json['assignment_ids'].toString().split(',').where((id) => id.isNotEmpty).toList() 
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'email': email,
      'profile_pic': profilePic,
      'department': department,
      'role': role,
    };
  }

  factory Teacher.mock() {
    return Teacher(
      id: "T101",
      userId: "1",
      name: "Mr. Kashish Sharma",
      email: "kashish.sharma@gndu.ac.in",
      profilePic: "https://ui-avatars.com/api/?name=Kashish+Sharma&background=0D8ABC&color=fff",
      department: "Computer Science",
      role: "Senior Lecturer",
    );
  }
}
