class Student {
  final String id;
  final String userId;
  final String name;
  final String rollNumber;
  final String department;
  final String classId;
  final String? subjectName;
  final String? email;
  final String? status; // For attendance logic: "Present", "Absent", or null
  final double? marks;   // For marks logic

  Student({
    required this.id,
    required this.userId,
    required this.name,
    required this.rollNumber,
    required this.department,
    required this.classId,
    this.email,
    this.subjectName,
    this.status,
    this.marks,
  });

  Student copyWith({String? status, double? marks, String? name, String? classId, String? department, String? userId}) {
    return Student(
      id: this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      rollNumber: this.rollNumber,
      department: department ?? this.department,
      classId: classId ?? this.classId,
      subjectName: this.subjectName,
      status: status ?? this.status,
      marks: marks ?? this.marks,
    );
  }

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: (json['id'] ?? json['roll_number'] ?? json['user_id']).toString(),
      userId: (json['user_id'] ?? json['id']).toString(),
      name: json['name'] ?? 'Unknown',
      email: json['email'],
      rollNumber: (json['roll_number'] ?? json['roll_no'] ?? '').toString(),
      department: json['department'] ?? json['course'] ?? '',
      classId: json['class_id'] ?? json['class'] ?? 'N/A',
      subjectName: json['subject_name'],
      status: json['status'],
      marks: json['marks'] != null ? double.tryParse(json['marks'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'email': email,
      'roll_number': rollNumber,
      'department': department,
      'class_id': classId,
      'subject_name': subjectName,
    };
  }

  static List<Student> mockList() {
    return [
      Student(id: "S1", userId: "U1", name: "Aman Preet Singh", rollNumber: "CS-2021-01", department: "Computer Science", classId: "CSE-A"),
      Student(id: "S2", userId: "U2", name: "Gurpreet Kaur", rollNumber: "CS-2021-02", department: "Computer Science", classId: "CSE-A"),
      Student(id: "S3", userId: "U3", name: "Hardik Pandia", rollNumber: "CS-2021-03", department: "Computer Science", classId: "CSE-B"),
      Student(id: "S4", userId: "U4", name: "Isha Gupta", rollNumber: "CS-2021-04", department: "Computer Science", classId: "CSE-B"),
      Student(id: "S5", userId: "U5", name: "Jaswinder Singh", rollNumber: "CS-2021-05", department: "Computer Science", classId: "CSE-C"),
      Student(id: "S6", userId: "U6", name: "Kunal Mehra", rollNumber: "CS-2021-06", department: "Computer Science", classId: "CSE-C"),
      Student(id: "S7", userId: "U7", name: "Lata Mangeshkar", rollNumber: "CS-2021-07", department: "Computer Science", classId: "CSE-A"),
      Student(id: "S8", userId: "U8", name: "Mehak Sharma", rollNumber: "CS-2021-08", department: "Computer Science", classId: "CSE-A"),
    ];
  }
}
