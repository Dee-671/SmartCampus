import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/live_attendance_service.dart';

class StudentActiveSessionsScreen extends StatefulWidget {
  const StudentActiveSessionsScreen({super.key});

  @override
  State<StudentActiveSessionsScreen> createState() => _StudentActiveSessionsScreenState();
}

class _StudentActiveSessionsScreenState extends State<StudentActiveSessionsScreen> {
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  List<dynamic> _activeSessions = [];
  bool _isLoading = true;
  String? _userClass;
  String? _studentId;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Normalization: Ensure student class is trimmed and uppercase
      _userClass = (prefs.getString("userClass") ?? "").trim().toUpperCase();
      _studentId = prefs.getString("studentId") ?? "";
    });
    _fetchSessions();
  }

  Future<void> _fetchSessions() async {
    if (_userClass == null || _userClass!.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final sessions = await _attendanceService.getActiveSessions(_userClass!);
      setState(() {
        _activeSessions = sessions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error fetching sessions: $e")),
        );
      }
    }
  }

  Future<void> _markAttendance(Map<String, dynamic> session) async {
    // 1. Check Service & Permissions
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError("Location Service Disabled", "Please enable GPS/Location in your phone settings.");
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError("Location Required", "Please enable GPS permissions to mark attendance.");
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showError("Permission Error", "GPS permissions are permanently denied. Please enable them in App Settings.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 2. Get Current Position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      // 3. Calculate distance locally (Backend does this too for verification)
      double sessionLat = double.tryParse(session['latitude'].toString()) ?? 0.0;
      double sessionLng = double.tryParse(session['longitude'].toString()) ?? 0.0;
      
      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        sessionLat,
        sessionLng,
      );

      // 4. API Call
      // Support both 'id' and 'session_id' as keys (backwards compatibility)
      int sessionIdValue = int.tryParse(session['id'].toString()) ?? 
                           int.tryParse(session['session_id'].toString()) ?? 0;

      if (sessionIdValue == 0) throw "Invalid Session ID";

      final result = await _attendanceService.markAttendance(
        studentId: _studentId!,
        sessionId: sessionIdValue,
        lat: position.latitude,
        lng: position.longitude,
        distance: distance,
      );

      if (mounted) {
        if (result['success'] == true || result['message']?.contains('success') == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Attendance Marked Successfully!"), backgroundColor: Colors.green),
          );
          
          // Wait 1.5 seconds so they can see the message, then go back
          Future.delayed(const Duration(milliseconds: 1500), () {
            if (mounted) Navigator.pop(context);
          });
        } else {
          _showError("Failed", result['message'] ?? "Could not mark attendance.");
        }
      }
    } catch (e) {
      _showError("Error", "Failed to mark attendance: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      appBar: AppBar(
        title: const Text("Active Sessions", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1A1F3D),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchSessions,
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : _userClass == null || _userClass!.isEmpty
              ? const Center(child: Text("Class ID not found. Please log in again."))
              : _activeSessions.isEmpty
                  ? _buildEmptyState()
                  : _buildSessionList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            "No Active Sessions for $_userClass",
            style: const TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text("Try refreshing or wait for your teacher to start a session.", style: TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSessionList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _activeSessions.length,
      itemBuilder: (context, index) {
        final session = _activeSessions[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        session['subject_name'] ?? "Unknown Subject",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A1F3D)),
                      ),
                    ),
                    _StatusBadge(mode: session['marking_mode'] ?? 'Strict'),
                  ],
                ),
                const SizedBox(height: 8),
                Text("Teacher: ${session['teacher_name'] ?? 'Faculty'}", style: TextStyle(color: Colors.grey.shade700)),
                const Divider(height: 24),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      "Ends at: ${session['end_time']?.toString().split(' ').last.substring(0, 5) ?? 'N/A'}",
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const Spacer(),
                    session['is_marked'] == true
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.green.withOpacity(0.3)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle, size: 16, color: Colors.green),
                              SizedBox(width: 4),
                              Text("MARKED", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      : ElevatedButton.icon(
                          onPressed: () => _markAttendance(session),
                          icon: const Icon(Icons.location_on, size: 16, color: Colors.white),
                          label: const Text("MARK PRESENT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A1F3D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String mode;
  const _StatusBadge({required this.mode});

  @override
  Widget build(BuildContext context) {
    final isStrict = mode == 'Strict';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isStrict ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isStrict ? Colors.orange.withOpacity(0.3) : Colors.green.withOpacity(0.3)),
      ),
      child: Text(
        mode,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isStrict ? Colors.orange.shade800 : Colors.green.shade800,
        ),
      ),
    );
  }
}