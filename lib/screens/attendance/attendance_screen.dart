import 'package:flutter/material.dart';
import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import '../../services/api_service.dart';
import '../../models/attendance_model.dart';
import 'package:geolocator/geolocator.dart'; // Ensure geolocator is in pubspec.yaml
import 'live/student_active_sessions_screen.dart';
import 'live/live_attendance_history_screen.dart';
import 'student_history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/live_attendance_service.dart';
import 'package:google_fonts/google_fonts.dart';

class AttendanceScreen extends StatefulWidget {
  final String studentId;
  const AttendanceScreen({super.key, required this.studentId});

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final ApiService apiService = ApiService();
  final LiveAttendanceService liveAttendanceService = LiveAttendanceService();
  late Future<AttendanceData> attendanceFuture;
  List<dynamic> _activeSessions = [];
  String? _studentClass;
  int _selectedSemester = 1;
  Timer? _refreshTimer;

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    _loadInitialSemester().then((_) => _initializeData());
  }

  Future<void> _loadInitialSemester() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _selectedSemester = prefs.getInt("userSemester") ?? 1;
        _studentClass = prefs.getString("userClass");
      });
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    String rawId = widget.studentId.toString();
    String cleanId = rawId.replaceAll(RegExp(r'[Ss]'), '').replaceFirst(RegExp(r'^0+'), '');
    int id = int.tryParse(cleanId) ?? 0;
    
    if (id == 0) {
      attendanceFuture = Future.error("Invalid student session ($rawId). Please re-login.");
    } else {
      // 1. Sync class info from prefs only once or if needed, but don't force-reset semester here
      final prefs = await SharedPreferences.getInstance();
      if (_studentClass == null) {
        _studentClass = prefs.getString("userClass");
      }
      
      // 2. Fetch with the CURRENTLY selected semester state
      attendanceFuture = apiService.fetchAttendanceData(id, semester: _selectedSemester);
      
      setState(() {}); // Trigger rebuild for the future
      
      // 3. Start polling for active sessions
      _startPolling();
    }
  }

  void _startPolling() {
    _refreshTimer?.cancel();
    _fetchActiveSessions(); // Initial fetch
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) _fetchActiveSessions();
    });
  }

  Future<void> _fetchActiveSessions() async {
    if (_studentClass == null) return;
    try {
      final sessions = await liveAttendanceService.getActiveSessions(_studentClass!.toUpperCase(), semester: _selectedSemester);
      if (mounted) {
        setState(() {
          _activeSessions = sessions;
        });
      }
    } catch (e) {
      debugPrint("Error fetching active sessions: $e");
    }
  }

  // --- ATTENDANCE MARKING LOGIC ---
  Future<void> _handleMarkAttendance(SubjectStats subject) async {
    try {
      // 1. Find correct active session for this subject and teacher
      final session = _activeSessions.firstWhere(
        (s) => s['subject_name'].toString().toLowerCase() == subject.name.toLowerCase() &&
               s['teacher_id']?.toString() == subject.teacherId.toString(),
        orElse: () => null,
      );

      if (session == null) {
        throw "No active session found for ${subject.name} by ${subject.teacherName}. Please refresh.";
      }

      int sessionId = int.tryParse(session['session_id'].toString()) ?? int.tryParse(session['id'].toString()) ?? 0;
      double teacherLat = double.tryParse(session['latitude'].toString()) ?? 0.0;
      double teacherLng = double.tryParse(session['longitude'].toString()) ?? 0.0;
      int allowedRadius = int.tryParse(session['radius'].toString()) ?? 100;

      // 2. Check Location Permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied)
          throw 'Location permissions denied.';
      }

      // 3. Get Current Position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 4. Local Geofencing Check (User Requirement 4)
      double distance = Geolocator.distanceBetween(
        position.latitude, position.longitude,
        teacherLat, teacherLng
      );

      if (distance > allowedRadius) {
        throw "You are outside allowed area. Distance: ${distance.toInt()}m (Max: ${allowedRadius}m)";
      }

      // 5. Call API
      final result = await apiService.markAttendance(
        studentId: int.tryParse(widget.studentId.toString()) ?? 0,
        sessionId: sessionId,
        lat: position.latitude,
        lng: position.longitude,
      );

      if (result['success'] == true) {
        _initializeData(); // Refresh everything
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Attendance marked successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw result['message'] ?? "Server error";
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Attendance Details", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
      ),
      body: FutureBuilder<AttendanceData>(
        key: ValueKey(_selectedSemester),
        future: attendanceFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("No data found."));
          }

          final data = snapshot.data!;
          final serverTime = (data as dynamic).serverTime ?? "Unknown";

          return RefreshIndicator(
            onRefresh: () async => _initializeData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileHeader(data.student, isDark),
                  const SizedBox(height: 20),
                  _buildSemesterSelector(isDark),
                  const SizedBox(height: 20),
                  _buildLiveAttendanceSystem(data, isDark),
                  const SizedBox(height: 32),
                  _buildDetailedRecordsButton(),
                  const SizedBox(height: 12),
                  _buildHistoryButton(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLiveAttendanceSystem(AttendanceData data, bool isDark) {
    if (_studentClass == null) {
      return const SizedBox();
    }

    final hasSession = _activeSessions.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLiveBanner(hasSession, isDark),
            const SizedBox(height: 24),
            Text(
              "Attendance Summary",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 12),
            _buildOverallCard(data.overall, isDark),
            const SizedBox(height: 24),
            Text(
              "Subject Breakdown",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 12),
            data.subjects.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        "No records found.",
                        style: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                      ),
                    ),
                  )
                : Column(
                    children: data.subjects
                        .map((s) => _buildSubjectCard(s, _activeSessions, isDark))
                        .toList(),
                  ),
          ],
        );
  }

  Widget _buildLiveBanner(bool hasSession, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasSession 
          ? Theme.of(context).colorScheme.primary.withOpacity(0.1) 
          : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: hasSession 
            ? Theme.of(context).colorScheme.primary.withOpacity(0.3) 
            : (isDark ? Colors.white10 : Colors.grey.shade200)
        ),
      ),
      child: Row(
        children: [
          Icon(hasSession ? Icons.radar : Icons.radar_outlined, 
               color: hasSession ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white38 : Colors.grey)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSession ? "Live Session Active" : "No Session Active", 
                  style: TextStyle(
                    fontWeight: FontWeight.bold, 
                    fontSize: 16, 
                    color: hasSession ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white70 : Colors.black87)
                  )
                ),
                Text(
                  hasSession 
                    ? "Active: ${_activeSessions.map((s) => s['teacher_name']).join(', ')}"
                    : "Wait for your teacher to start a session.", 
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey),
                ),
              ],
            ),
          ),
          if (hasSession)
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentActiveSessionsScreen())),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary, 
                foregroundColor: Colors.white, 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
              ),
              child: const Text("Join Now"),
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveAttendanceHistoryScreen())),
        icon: const Icon(Icons.history),
        label: const Text("View Geofencing History"),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: Theme.of(context).colorScheme.primary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildDetailedRecordsButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentAttendanceHistoryScreen())),
        icon: const Icon(Icons.list_alt_rounded, color: Colors.white),
        label: const Text("View Detailed Records", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Theme.of(context).colorScheme.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildProfileHeader(UserProfile student, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.2),
                radius: 25,
                child: const Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  student.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 25),
          _profileRow(Icons.school, "Class: ${student.className}"),
          const SizedBox(height: 8),
          _profileRow(Icons.numbers, "Roll No: ${student.rollNo}"),
          const SizedBox(height: 8),
          _profileRow(Icons.business_center, "Dept: ${student.department}"),
        ],
      ),
    );
  }

  Widget _profileRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white.withOpacity(0.7)),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 14)),
      ],
    );
  }

  Widget _buildSemesterSelector(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_view_day, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text("Select Semester:", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
          const Spacer(),
          DropdownButton<int>(
            value: _selectedSemester,
            underline: const SizedBox(),
            items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(
              value: s,
              child: Text("Semester $s", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            )).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedSemester = val;
                });
                SharedPreferences.getInstance().then((prefs) {
                  prefs.setInt("userSemester", val);
                });
                _initializeData();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOverallCard(OverallStats overall, bool isDark) {
    // SECURITY FIX: Ensure non-finite numbers (NaN/Infinity) don't crash UI
    final double attendedValue = (overall.attended.toDouble().isFinite)
        ? overall.attended.toDouble()
        : 0.0;
    final double absentValue = (overall.absent.toDouble().isFinite)
        ? overall.absent.toDouble()
        : 0.0;
    final String displayPercentage = (overall.percentage.isFinite)
        ? "${overall.percentage.toInt()}%"
        : "0%";

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 110,
            width: 110,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 35,
                    sections: [
                      PieChartSectionData(
                        color: Colors.green,
                        value: attendedValue,
                        title: '',
                        radius: 12,
                      ),
                      PieChartSectionData(
                        color: isDark ? Colors.red.shade300 : Colors.red.shade400,
                        value: absentValue,
                        title: '',
                        radius: 12,
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayPercentage,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    Text(
                      "TOTAL",
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white38 : Colors.grey,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 30),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _miniStat(Colors.green, "Attended: ${overall.attended}", isDark),
                const SizedBox(height: 8),
                _miniStat(isDark ? Colors.red.shade300 : Colors.red.shade400, "Absent: ${overall.absent}", isDark),
                const SizedBox(height: 12),
                Text(
                  "Total Classes: ${overall.total}",
                  style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(Color color, String text, bool isDark) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.black87),
        ),
      ],
    );
  }

  Widget _buildSubjectCard(SubjectStats s, List<dynamic> activeSessions, bool isDark) {
    // SECURITY FIX: Clamp progress value between 0.0 and 1.0 and handle NaN
    final double progressValue = (s.percentage / 100).isFinite
        ? (s.percentage / 100).clamp(0.0, 1.0)
        : 0.0;
    final String subjectPercent = (s.percentage.isFinite)
        ? "${s.percentage}%"
        : "0%";

    final bool isLive = activeSessions.any((session) => 
      session['subject_name'].toString().toLowerCase() == s.name.toLowerCase() &&
      session['teacher_id']?.toString() == s.teacherId.toString()
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          s.name,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        if (isLive) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.red.withOpacity(0.2) : Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              "LIVE",
                              style: TextStyle(color: isDark ? Colors.red.shade300 : Colors.red.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Teacher: ${s.teacherName}",
                      style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    if (s.statusMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          s.statusMessage!,
                          style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      "${s.attended} / ${s.total} Classes",
                      style: TextStyle(color: isDark ? Colors.white38 : Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                Text(
                  subjectPercent,
                  style: TextStyle(
                    color: (s.percentage >= 75) ? Colors.green : (isDark ? Colors.red.shade300 : Colors.red),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value: progressValue,
              backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
              color: (s.percentage >= 75) ? Theme.of(context).colorScheme.primary : Colors.redAccent,
              minHeight: 8,
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLive ? () => _handleMarkAttendance(s) : null,
                icon: Icon(isLive ? Icons.location_on : Icons.location_off, size: 18),
                label: Text(
                  isLive ? "Mark Presence" : "No Session Active",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLive ? Theme.of(context).colorScheme.primary.withOpacity(0.1) : Theme.of(context).disabledColor.withOpacity(0.05),
                  foregroundColor: isLive ? Theme.of(context).colorScheme.primary : (isDark ? Colors.white24 : Colors.grey),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
