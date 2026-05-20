import 'package:shared_preferences/shared_preferences.dart';
class AppConfig {
  // Toggle this for Production vs local Development
  static const bool isProduction = false;

  // The central IP/Domain for the entire app
  static String customDevIp = "10.141.85.64";
  static String get devServerUrl => "http://$customDevIp/smart_campus/api/";
  static const String prodServerUrl = "https://yourdomain.com/";
  static String get devBaseUrl => devServerUrl;
  static String get prodBaseUrl => "${prodServerUrl}api/";
 
  static String get serverUrl => isProduction ? prodServerUrl : "http://$customDevIp/smart_campus/api/";
  static String get baseUrl => isProduction ? prodBaseUrl : devBaseUrl;
 
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Load saved IP or fallback to current IP
    customDevIp = prefs.getString("custom_server_ip") ?? "10.141.85.64";
  }

  static Future<void> setCustomIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("custom_server_ip", ip);
    customDevIp = ip;
  }

  // API Endpoints
  static const String login = "auth/login";
  static const String signup = "auth/signup";
  static const String forgotPassword = "auth/forgot-password";
  static const String resetPassword = "auth/reset-password";
  static const String studentSummary = "students/dashboard";
  static const String teacherSummary = "teacher/dashboard";
  static const String adminSummary = "admin/dashboard";
  static const String adminStudents = "admin/students/list";
  static const String adminTeachers = "admin/teachers/list";
  static const String adminUpdateStudent = "students/update";
  static const String adminDeleteStudent = 'admin/students/delete';
  static const String adminAddUser = "admin/users/add";
  static const String adminUpdateUser = "admin/users/update";
  static const String adminDeleteUser = "admin/users/delete";
  static const String adminAssignSubject = 'admin/subjects/assign';
  static const String adminUnassignSubject = 'admin/subjects/unassign';
  static const String adminAddSubject = 'admin/subjects/add';
  static const String adminSubjectsList = 'admin/subjects/list';
  static const String adminTeachersList = "admin/teachers/list";
  static const String adminClassesList = "admin/classes/list";
  static const String adminAddClass = "admin/classes/add";
  static const String adminUpdateClass = "admin/classes/update";
  static const String adminDeleteClass = "admin/classes/delete";
  static const String teacherSubjects = "teachers/list";
  static const String teacherStudentsList = "students/teacher";
  static const String teacherSaveMarks = "teachers/marks/save";
  static const String teacherMarksHistory = "teachers/marks/history";
  static const String teacherMarksDetails = "teachers/marks/details";
  static const String teacherMarksDelete = "teachers/marks/delete";
  static const String timetableAdminClass = "timetable/admin/class";
  static const String timetableSlots = "timetable/slots";
  static const String timetableAddSlot = "timetable/slots/add";
  static const String timetableDeleteSlot = "timetable/slots/delete";
  static const String timetableAdminSave = "timetable/admin/save";
  static const String audienceContext = "announcements/audience-context";
  
  // Helper for safe URL construction
  static String getFileUrl(String? path) {
    if (path == null || path.isEmpty) return "";
    String base = serverUrl;
    if (!base.endsWith('/')) base += '/';
    // Remove leading slash from path if it exists
    String cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return base + Uri.encodeFull(cleanPath);
  }

  static bool isImage(String? path) {
    if (path == null) return false;
    final parts = path.toLowerCase().split('.');
    if (parts.length < 2) return false;
    final ext = parts.last;
    return ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext);
  }
}
