import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/screens/auth/login_screen.dart';
import 'package:my_app/services/api_service.dart';
import 'package:my_app/models/attendance_model.dart';
import '../attendance/attendance_screen.dart';
import '../timetable/timetable_screen.dart';
import '../announcements/announcements_screen.dart';
import '../../services/smart_api_service.dart';
import '../../config/app_config.dart';
import '../notes/notes_screen.dart';
import '../notes/student_subject_selection_screen.dart';
import '../students/student_performance_screen.dart';
import '../quiz/student_quiz_list_screen.dart';
import '../papers/question_paper_list_screen.dart';
import '../date_sheet/student/student_date_sheet_view_screen.dart';
import '../support/queries_dashboard_screen.dart';
import '../support/emergency_support_screen.dart';
import '../attendance/live/student_active_sessions_screen.dart';
import '../../services/live_attendance_service.dart';
import '../../widgets/theme_toggle_button.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import '../../theme/theme_manager.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // STATE VARIABLES
  String userName = "Student";
  String searchQuery = "";
  int selectedTabIndex = 0; // 0=All, 1=Academic, 2=Services, 3=Other

  String? loggedInStudentId;
  String? displayRollNo;
  String? userClass;
  String userEmail = "";
  int _userSemester = 1;
  // NEW SERVICE
  final SmartApiService _smartApi = SmartApiService();
  final ApiService _apiService = ApiService();
  final LiveAttendanceService _liveApi = LiveAttendanceService();
  
  bool isRefreshing = false;
  bool isLoadingAttendance = false;
  double liveAttendancePercentage = 0.0;
  int attendedCount = 0;
  int totalClasses = 0;

  Timer? _liveSessionTimer;
  Map<String, dynamic>? _activeSession;

  Future<void> _fetchDashboardData() async {
    if (loggedInStudentId == null || loggedInStudentId == "0") return;
    
    setState(() {
      isRefreshing = true;
      isLoadingAttendance = true; // Properly set loading state
    });

    final prefs = await SharedPreferences.getInstance();
    _userSemester = prefs.getInt("userSemester") ?? 1;
    
    try {
      // 1. Fetch General Summary (Name, Alerts, etc.)
      final response = await _smartApi.get(AppConfig.studentSummary);
      final responseData = json.decode(response.body);
      
      // FIX: The backend returns 'status' => 'success', not 'success' => true
      bool isSuccess = responseData['success'] == true || responseData['status'] == 'success';

      if (isSuccess) {
        final data = responseData['data'];
        if (mounted) {
          setState(() {
            userName = data['name'] ?? userName;
            userEmail = data['email'] ?? "";
            
            // Sync Roll Number/Student ID
            if (data['roll_number'] != null && data['roll_number'] != 'N/A') {
              displayRollNo = data['roll_number'].toString();
            }
            
            // Sync Class
            if (data['class_id'] != null) {
              userClass = data['class_id'];
            }

            // Sync Logged In Student ID (if server has a better/merged one)
            if (data['student_id'] != null && data['student_id'] != loggedInStudentId) {
              loggedInStudentId = data['student_id'].toString();
            }
            
            // Sync Semester
            if (data['semester'] != null) {
              final int serverSem = int.tryParse(data['semester'].toString()) ?? 1;
              if (serverSem != _userSemester) {
                _userSemester = serverSem;
                prefs.setInt("userSemester", _userSemester);
              }
            }

            // Initially get percentage from summary if available
            if (data['attendance'] != null) {
              liveAttendancePercentage = (data['attendance']['percentage'] as num).toDouble();
            }

            // Persist all fields in SharedPreferences for next app launch
            SharedPreferences.getInstance().then((prefs) {
              prefs.setString("userName", userName);
              prefs.setString("userEmail", userEmail);
              if (loggedInStudentId != null) prefs.setString("studentId", loggedInStudentId!);
              if (displayRollNo != null) prefs.setString("displayRollNo", displayRollNo!);
              if (userClass != null) prefs.setString("userClass", userClass!);
            });
            
            // Update badges and hide them if count is 0
            _updateBadge("Timetable", data['upcoming_classes_count'] != null && data['upcoming_classes_count'] > 0 
                ? "${data['upcoming_classes_count']} Classes" : null);
            
            _updateBadge("Notice Board", data['alerts_count'] != null && data['alerts_count'] > 0 
                ? "${data['alerts_count']} Alerts" : null);
          });
        }
      }

      // 2. Fetch LIVE Attendance Details (for 100% sync with attendance module)
      String cleanId = loggedInStudentId!.replaceAll(RegExp(r'[Ss]'), '').replaceFirst(RegExp(r'^0+'), '');
      final attendanceData = await _apiService.fetchAttendanceData(
        int.parse(cleanId),
        semester: _userSemester,
      );
      
      if (mounted) {
        setState(() {
          liveAttendancePercentage = attendanceData.overall.percentage;
          attendedCount = attendanceData.overall.attended;
          totalClasses = attendanceData.overall.total;
        });
      }
    } catch (e) {
      debugPrint("Dashboard Fetch Error: $e");
    } finally {
      if (mounted) {
        setState(() {
          isRefreshing = false;
          isLoadingAttendance = false;
        });
      }
    }
  }

  void _updateBadge(String title, String? newBadge) {
    for (var item in allGridItems) {
      if (item["title"] == title) {
        if (newBadge == null || newBadge.isEmpty) {
          item.remove("badge");
        } else {
          item["badge"] = newBadge;
        }
        break;
      }
    }
  }


  final List<Map<String, dynamic>> allGridItems = [
    {
      "title": "Attendance",
      "category": "Academic",
      "isAttendance": true,
      "icon": Icons.pie_chart, // <--- ADD THIS LINE to prevent null errors
    },

    {
      "title": "Notes",
      "category": "Academic",
      "icon": Icons.description_outlined,
      "badgeColor": Colors.green.shade50,
      "badgeText": Colors.green.shade700,
    },
    {
      "title": "Timetable",
      "category": "Academic",
      "icon": Icons.watch_later_outlined,
      "badgeColor": Colors.blue.shade50,
      "badgeText": Colors.blue.shade700,
    },
    {
      "title": "Notice Board",
      "category": "Other",
      "icon": Icons.campaign_outlined,
      "badgeColor": Colors.red.shade50,
      "badgeText": Colors.red.shade700,
    },
    {
      "title": "Performance",
      "category": "Academic",
      "icon": Icons.trending_up,
      "badgeColor": Colors.purple.shade50,
      "badgeText": Colors.purple.shade700,
    },
    {
      "title": "Monthly Quiz",
      "category": "Academic",
      "icon": Icons.quiz_outlined,
      "badgeColor": Colors.orange.shade50,
      "badgeText": Colors.deepOrange.shade700,
    },
    {
      "title": "Old Question Papers",
      "category": "Academic",
      "icon": Icons.menu_book_outlined,
    },
    {
      "title": "Datesheet",
      "category": "Academic",
      "icon": Icons.calendar_today_outlined,
    },
    {
      "title": "Support & Queries",
      "category": "Services",
      "icon": Icons.support_agent_outlined,
      "badge": "1 Reply",
      "badgeColor": Colors.teal.shade50,
      "badgeText": Colors.teal.shade700,
    },
    {
      "title": "SOS Emergency",
      "category": "Services",
      "icon": Icons.sos_outlined,
      "badge": "EMERGENCY",
      "badgeColor": Colors.red.shade50,
      "badgeText": Colors.red.shade900,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString("userName") ?? "Student";
      userEmail = prefs.getString("userEmail") ?? "";
      // Removed hardcoded fallback to "618"
      loggedInStudentId = prefs.getString("studentId") ?? "0";
      userClass = prefs.getString("userClass") ?? "CSE-A"; // Default to CSE-A if not set
      _userSemester = prefs.getInt("userSemester") ?? 1;
    });

    if (loggedInStudentId != "0") {
      _fetchDashboardData();
      _startLivePolling();
    }
  }

  void _startLivePolling() {
    _liveSessionTimer?.cancel();
    _checkLiveSession(); // Initial check
    _liveSessionTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) _checkLiveSession();
    });
  }

  Future<void> _checkLiveSession() async {
    if (userClass == null) return;
    try {
      final sessions = await _liveApi.getActiveSessions(userClass!.toUpperCase(), semester: _userSemester);
      if (mounted) {
        setState(() {
          // Only show session if it hasn't been marked by this student yet
          _activeSession = sessions.firstWhere(
            (s) => s['is_marked'] != true,
            orElse: () => null,
          );
        });
      }
    } catch (e) {
      debugPrint("Live Polling Error: $e");
    }
  }

  @override
  void dispose() {
    _liveSessionTimer?.cancel();
    super.dispose();
  }

  // -----------------------------------------------------------------
  // SECURE LOGOUT LOGIC (With Confirmation Popup)
  // -----------------------------------------------------------------
  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          "Logout",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text("Are you sure you want to securely log out?"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), // Closes Dialog
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              
              // Only clear authentication-related data to preserve 'Remember Me' and other settings
              await prefs.remove("isLoggedIn");
              await prefs.remove("session_token");
              await prefs.remove("studentId");
              await prefs.remove("userRole");
              await prefs.remove("userName");
              await prefs.remove("expires_at");

              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text(
              "Logout",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------
  // DYNAMIC FILTERING ENGINE
  // Runs automatically whenever search text or clicked tabs change!
  // -----------------------------------------------------------------
  List<Map<String, dynamic>> get _filteredItems {
    List<Map<String, dynamic>> filtered = List.from(allGridItems);

    // 1. Filter by clicked Tabs
    if (selectedTabIndex == 1) {
      filtered = filtered
          .where((item) => item["category"] == "Academic")
          .toList();
    } else if (selectedTabIndex == 2) {
      filtered = filtered
          .where((item) => item["category"] == "Services")
          .toList();
    } else if (selectedTabIndex == 3) {
      filtered = filtered.where((item) => item["category"] == "Other").toList();
    }

    // 2. Filter by typed Search Query
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((item) {
        return item["title"].toString().toLowerCase().contains(
          searchQuery.toLowerCase(),
        );
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Blurred Dashboard Background
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.3 : 0.6,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Image.asset(
                  'assets/dashboard_bg.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          
          CustomScrollView(
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(child: _buildLiveSessionAlert()),
              SliverToBoxAdapter(child: _buildAlertBanner()),
              _buildSliverGrid(),
            ],
          ),
        ],
      ),
    );
  }

  // 1. COLLAPSING HEADER (SLIVER APP BAR)
  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 280.0,
      pinned: true,
      elevation: 0,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: _buildHeaderBackground(),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: _buildTabRibbon(),
      ),
    );
  }

  Widget _buildHeaderBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary.withOpacity(0.8),
            Theme.of(context).colorScheme.secondary.withOpacity(0.3),
          ],
        ),
      ),
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfileRow(),
          const SizedBox(height: 25),
          _buildSearchField(),
        ],
      ),
    );
  }

  Widget _buildProfileRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _showProfileSheet(),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : "?",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome,",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          userClass ?? "Student",
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.0),
          child: ThemeToggleButton(),
        ),
        IconButton(
          onPressed: _handleLogout,
          icon: const Icon(Icons.logout, color: Colors.white, size: 26),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        onChanged: (value) => setState(() => searchQuery = value),
        decoration: InputDecoration(
          hintText: "Search features...",
          hintStyle: TextStyle(color: Theme.of(context).hintColor, fontSize: 16),
          border: InputBorder.none,
          prefixIcon: Icon(
            Icons.search,
            color: isDark ? Colors.white38 : Colors.grey.shade700,
            size: 26,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildTabRibbon() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.05),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTab("All", 0),
          _buildTab("Academic", 1),
          _buildTab("Services", 2),
          _buildTab("Other", 3),
        ],
      ),
    );
  }

  // HELPER: Generates Dynamic Clickable Tabs
  Widget _buildTab(String title, int index) {
    bool isSelected = selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        // Pushing Tab updates state instantly!
        setState(() {
          selectedTabIndex = index;
        });
      },
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          if (isSelected) // Draws white underline indicator underneath selected tab
            Container(
              height: 4,
              width: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(color: Colors.white.withOpacity(0.5), blurRadius: 4),
                ],
              ),
            )
          else
            const SizedBox(height: 4),
        ],
      ),
    );
  }

  // 2. ALERT BANNER
  Widget _buildAlertBanner() {
    if (isLoadingAttendance) return const SizedBox();

    // Only show if attendance is below 75%
    if (liveAttendancePercentage >= 75.0) return const SizedBox();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1), // Adaptive light red background
        border: Border.all(color: Colors.red.withOpacity(0.3), width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.redAccent,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Warning! Your live attendance is ${liveAttendancePercentage.toInt()}%. You need at least 75% to appear in exams. Attend more classes!",
              style: const TextStyle(
                color: Colors.red,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. GRID MENU LIST (SLIVER)
  Widget _buildSliverGrid() {
    final items = _filteredItems;

    if (items.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(top: 50.0),
            child: Text(
              "No features found matching your search.",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.only(left: 24, right: 24, bottom: 24),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.85,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return _buildGridCard(items[index]);
          },
          childCount: items.length,
        ),
      ),
    );
  }

  // 4. INDIVIDUAL GRID CARD COMPONENT
  Widget _buildGridCard(Map<String, dynamic> item) {
    bool isAttendance = item["isAttendance"] == true;
    bool hasBadge = item.containsKey("badge");

    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          // --- UPDATE YOUR ONTAP LOGIC TO THIS ---
          onTap: () {
            if (item["title"] == "Attendance") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AttendanceScreen(
                    studentId: loggedInStudentId ?? "0",
                  ),
                ),
              ).then(
                (_) => _fetchDashboardData(),
              ); // Refreshes the dashboard when you come back.
            } else if (item["title"] == "Notes") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentSubjectSelectionScreen(),
                ),
              );
            } else if (item["title"] == "Timetable") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TimetableScreen(),
                ),
              );
            } else if (item["title"] == "Performance") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentPerformanceScreen(),
                ),
              );
            } else if (item["title"] == "Notice Board") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AnnouncementsScreen(),
                ),
              );
            } else if (item["title"] == "Monthly Quiz") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentQuizListScreen(),
                ),
              );
            } else if (item["title"] == "Old Question Papers") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const QuestionPaperListScreen(),
                ),
              );
            } else if (item["title"] == "Datesheet") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudentDateSheetViewScreen(),
                ),
              );
            } else if (item["title"] == "Support & Queries") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const QueriesDashboardScreen(),
                ),
              ).then((_) => _fetchDashboardData());
            } else if (item["title"] == "SOS Emergency") {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EmergencySupportScreen(),
                ),
              );
            }
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isAttendance
                  ? _buildAttendanceRing()
                  : Icon(
                      item["icon"],
                      size: 42,
                      color: Theme.of(context).colorScheme.primary,
                    ),

              const SizedBox(height: 14),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  item["title"],
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              if (hasBadge)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: item["badgeColor"],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item["badge"],
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: item["badgeText"],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceRing() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isLoadingAttendance && liveAttendancePercentage == 0) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 55,
          height: 55,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: liveAttendancePercentage / 100, // Live percentage
                strokeWidth: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  liveAttendancePercentage >= 75 ? Colors.green : Colors.red,
                ),
              ),
              Text(
                "${liveAttendancePercentage.toInt()}%",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
        if (totalClasses > 0) ...[
          const SizedBox(height: 8),
          Text(
            "$attendedCount / $totalClasses",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ],
    );
  }

  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: isDark ? Colors.white24 : Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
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
                          border: Border.all(color: const Color(0xFF5A7BFF).withOpacity(0.2), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: const Color(0xFF5A7BFF).withOpacity(0.1),
                          child: Text(
                            userName.isNotEmpty ? userName[0].toUpperCase() : "?",
                            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF5A7BFF)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        userName,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                      ),
                      Text(
                        "Student Profile",
                        style: TextStyle(fontSize: 14, color: isDark ? Colors.white38 : Colors.grey.shade600, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 32),
                      _buildProfileCard([
                        _buildProfileTile(Icons.email_outlined, "Email Address", userEmail.isEmpty ? "Not available" : userEmail),
                        _buildProfileTile(Icons.class_outlined, "Department / Class", userClass ?? "N/A"),
                        _buildProfileTile(Icons.badge_outlined, "Roll Number", displayRollNo ?? loggedInStudentId ?? "N/A"),
                        _buildProfileTile(Icons.verified_outlined, "Academic Status", "Regular"),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileCard(List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildProfileTile(IconData icon, String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.1) : Colors.white, 
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
              ]
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF5A7BFF)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : Colors.grey, fontWeight: FontWeight.bold)),
                Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildLiveSessionAlert() {
    if (userClass == null || _activeSession == null) return const SizedBox();

    final subject = _activeSession!['subject_name'] ?? "Class";

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5A7BFF), Color(0xFF8BA4FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5A7BFF).withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              _PulseIcon(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                  child: const Icon(Icons.radar, color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "LIVE SESSION",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1.2),
                    ),
                    Text(
                      subject,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StudentActiveSessionsScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF5A7BFF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                child: const Text("MARK NOW", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
  }
}

class _PulseIcon extends StatefulWidget {
  final Widget child;
  const _PulseIcon({required this.child});

  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _animation = Tween<double>(begin: 1.0, end: 1.2).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _animation, child: widget.child);
  }
}
