class ClassModel {
  final String id;
  final String className;
  final String? batch;
  final int semester;
  final int studentCount;

  ClassModel({
    required this.id,
    required this.className,
    this.batch,
    this.semester = 1,
    this.studentCount = 0,
  });

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      id: json['id'].toString(),
      className: json['class_name'] ?? 'Unknown',
      batch: json['batch'],
      semester: int.tryParse(json['semester']?.toString() ?? '1') ?? 1,
      studentCount: int.tryParse(json['student_count']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'class_name': className,
      'batch': batch,
      'semester': semester,
    };
  }
}
