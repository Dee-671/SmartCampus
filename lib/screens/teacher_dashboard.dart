import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'auth/login_screen.dart';
import '../models/teacher_model.dart';
import '../widgets/module_card.dart';
import '../services/smart_api_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/theme_toggle_button.dart';
import '../../config/app_config.dart';
import 'dart:convert';
import 'attendance/take_attendance_screen.dart';
import 'notes/upload_notes_screen.dart';
import 'marks/teacher_performance_screen.dart';
import 'timetable/timetable_screen.dart';
import 'announcements/announcements_screen.dart';
import 'attendance/live/teacher_live_session_screen.dart';
import 'attendance/manage_sessions_screen.dart';
import 'attendance/attendance_analytics_screen.dart';
import 'quiz/teacher_quiz_screen.dart';
import 'papers/question_paper_list_screen.dart';
import 'date_sheet/teacher/admin_date_sheet_list_screen.dart';
import 'support/queries_dashboard_screen.dart';
import 'support/emergency_support_screen.dart';
import 'students/manage_students_screen.dart';
import 'notes/notes_screen.dart';
import 'marks/assign_marks_screen.dart';
import '../theme/theme_manager.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  _TeacherDashboardState createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final SmartApiService _smartApi = SmartApiService();
  Map<String, dynamic> _teacherData = {
    "name": "Loading...",
    "role": "Teacher",
    "email": "Loading...",
    "department": "Loading...",
    "teacher_id": "Loading...",
    "profile_pic": ""
  };
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTeacherProfile();
  }

  Future<void> _fetchTeacherProfile() async {
    setState(() => _isLoading = true);
    try {
      final response = await _smartApi.get(AppConfig.teacherSummary);
      final responseData = json.decode(response.body);
      bool isSuccess = responseData['success'] == true || responseData['status'] == 'success';
      if (isSuccess) {
        setState(() {
          _teacherData = responseData['data'];
        });
      }
    } catch (e) {
      // Handled
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: isDark ? Colors.black : Colors.grey.shade50,
      appBar: _buildAppBar(_teacherData['name'], _teacherData['profile_pic'] ?? ""),
      body: Stack(
        children: [
          // Blurred Dashboard Background
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.25 : 0.4,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Image.asset(
                  'assets/dashboard_bg.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SafeArea(child: _buildBody(_teacherData)),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(String teacherName, String profilePic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      toolbarHeight: 80,
      title: GestureDetector(
        onTap: () => _showProfileSheet(),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: profilePic.isNotEmpty ? NetworkImage(profilePic) : null,
              child: profilePic.isEmpty ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Welcome,",
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    teacherName,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.0),
            child: ThemeToggleButton(),
          ),
        ),
        IconButton(
          onPressed: _fetchTeacherProfile, // Can serve as refresh
          icon: const Icon(Icons.refresh_rounded, color: Colors.indigo),
        ),
        IconButton(
          onPressed: _handleLogout,
          icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Are you sure you want to log out of the Teacher panel?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await AuthService.logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(Map<String, dynamic> teacher) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          _buildRoleBadge(teacher['role'] ?? "Teacher"),
          const SizedBox(height: 24),
          Text(
            "Manage your Classes",
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Quick access to your teaching modules",
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade400 : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              ModuleCard(
                title: "Live Geofencing",
                icon: Icons.radar,
                color: Colors.teal,
                onTap: () => _navigate(const TeacherLiveSessionScreen()),
              ),
              ModuleCard(
                title: "Take Attendance",
                icon: Icons.fact_check_rounded,
                color: Colors.indigo,
                onTap: () => _navigate(const TakeAttendanceScreen()),
              ),
              ModuleCard(
                title: "Manage Sessions",
                icon: Icons.history_edu_rounded,
                color: Colors.brown,
                onTap: () => _navigate(const ManageSessionsScreen()),
              ),
              ModuleCard(
                title: "Attendance Analytics",
                icon: Icons.analytics_outlined,
                color: Colors.cyan,
                onTap: () => _navigate(const AttendanceAnalyticsScreen()),
              ),
              ModuleCard(
                title: "Academic Notes",
                icon: Icons.history_edu_rounded,
                color: Colors.orange,
                onTap: () => _navigate(const NotesScreen(isTeacher: true)),
              ),
              ModuleCard(
                title: "Manage Students",
                icon: Icons.manage_accounts_rounded,
                color: Colors.blue,
                onTap: () => _navigate(const ManageStudentsScreen()),
              ),
              ModuleCard(
                title: "Class Performance",
                icon: Icons.trending_up,
                color: Colors.green,
                onTap: () => _navigate(const TeacherPerformanceScreen()),
              ),
              ModuleCard(
                title: "Assign Marks",
                icon: Icons.grade_rounded,
                color: Colors.amber.shade700,
                onTap: () => _navigate(const AssignMarksScreen()),
              ),
              ModuleCard(
                title: "Timetable",
                icon: Icons.calendar_today_rounded,
                color: Colors.purple,
                onTap: () => _navigate(const TimetableScreen()),
              ),
              ModuleCard(
                title: "Announcements",
                icon: Icons.campaign_rounded,
                color: Colors.redAccent,
                onTap: () => _navigate(const AnnouncementsScreen()),
              ),
              ModuleCard(
                title: "Monthly Quizzes",
                icon: Icons.quiz_rounded,
                color: Colors.pinkAccent,
                onTap: () => _navigate(const TeacherQuizScreen()),
              ),
              ModuleCard(
                title: "Question Papers",
                icon: Icons.history_edu_rounded,
                color: Colors.deepPurple,
                onTap: () => _navigate(const QuestionPaperListScreen()),
              ),
              ModuleCard(
                title: "Date Sheet",
                icon: Icons.calendar_month_rounded,
                color: Colors.deepOrange,
                onTap: () => _navigate(const AdminDateSheetListScreen()),
              ),
              ModuleCard(
                title: "Support & Queries",
                icon: Icons.support_agent_rounded,
                color: Colors.teal,
                onTap: () => _navigate(const QueriesDashboardScreen()),
              ),
              ModuleCard(
                title: "Emergency SOS",
                icon: Icons.sos_rounded,
                color: Colors.red,
                onTap: () => _navigate(const EmergencySupportScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.indigo.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        role.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.indigo,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  void _showProfileSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.65,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey.shade300, 
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? Colors.indigo.shade400.withOpacity(0.3) : Colors.indigo.shade100, 
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 55,
                        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.indigo.shade50,
                        backgroundImage: _teacherData['profile_pic'] != null && _teacherData['profile_pic'].isNotEmpty 
                          ? NetworkImage(_teacherData['profile_pic']) 
                          : null,
                        child: _teacherData['profile_pic'] == null || _teacherData['profile_pic'].isEmpty 
                          ? Icon(Icons.person, size: 60, color: isDark ? Colors.indigo.shade300 : Colors.indigo) 
                          : null,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _teacherData['name'] ?? "Teacher",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 26, 
                        fontWeight: FontWeight.bold, 
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _teacherData['role']?.toUpperCase() ?? "TEACHER",
                        style: GoogleFonts.inter(
                          fontSize: 12, 
                          color: isDark ? Colors.indigo.shade300 : Colors.indigo, 
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildProfileCard([
                      _buildProfileTile(Icons.email_outlined, "Email Address", _teacherData['email'] ?? "Not available", isDark),
                      _buildProfileTile(Icons.work_outline, "Department", _teacherData['department'] ?? "General", isDark),
                      _buildProfileTile(Icons.badge_outlined, "Teacher ID", _teacherData['teacher_id'] ?? "N/A", isDark),
                      _buildProfileTile(Icons.verified_outlined, "Account Status", "Verified Professional", isDark),
                    ], isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(List<Widget> children, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A).withOpacity(0.5) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildProfileTile(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isDark ? [] : [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4, offset: const Offset(0, 2)),
              ],
            ),
            child: Icon(icon, color: isDark ? Colors.indigo.shade300 : Colors.indigo, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 15, 
                    fontWeight: FontWeight.w600, 
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigate(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }
}
