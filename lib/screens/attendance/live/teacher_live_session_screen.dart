import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vibration/vibration.dart';
import '../../../services/live_attendance_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'widgets/teacher_session_widgets.dart';

class TeacherLiveSessionScreen extends StatefulWidget {
  const TeacherLiveSessionScreen({super.key});

  @override
  State<TeacherLiveSessionScreen> createState() => _TeacherLiveSessionScreenState();
}

class _TeacherLiveSessionScreenState extends State<TeacherLiveSessionScreen> {
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  bool _isSessionActive = false;
  bool _isExtending = false;
  bool _isLoading = false;
  int? _currentSessionId;
  Position? _currentPosition;
  Timer? _locationUpdateTimer;

  // Form Fields
  String? _selectedSubject;
  int? _selectedAssignmentId;
  int? _selectedSubjectId;
  String? _selectedClass;
  TextEditingController _classroomController = TextEditingController();
  double _radius = 50.0;
  int _setupDuration = 15; // Used ONLY for the Setup Dropdown
  int _activeDuration = 15; // Used for the actual running session
  String _markingMode = 'Strict'; // 'Strict' or 'Relaxed'
  int _selectedSemester = 6;
  
  // Timer state
  Timer? _countdownTimer;
  Duration _remainingTime = Duration.zero;
  DateTime? _sessionEndTime;

  List<dynamic> _subjects = [];
  List<String> _availableClasses = []; // Managed dynamically
  bool _isLoadingSubjects = true;
  List<dynamic> _attendanceList = [];
  Timer? _attendanceRefreshTimer;

  List<String> _systemClasses = [];

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
    _fetchActiveSession();
  }

  Future<void> _fetchActiveSession() async {
    setState(() => _isLoading = true);
    
    final result = await _attendanceService.getTeacherActiveSession();
    if (result['success'] == true && result['data'] != null) {
      final sessionData = result['data'];
      
      final serverTime = DateTime.tryParse(sessionData['server_time'] ?? '') ?? DateTime.now();
      final endTime = DateTime.tryParse(sessionData['end_time'] ?? '') ?? DateTime.now();
      
      final timeOffset = DateTime.now().difference(serverTime);
      final accurateLocalEndTime = endTime.add(timeOffset);
      
      final remaining = accurateLocalEndTime.difference(DateTime.now());
      if (remaining.isNegative || remaining == Duration.zero) {
         _endSessionLocallyOnly();
      } else {
        setState(() {
          _isSessionActive = true;
          _currentSessionId = int.tryParse(sessionData['id'].toString());
          _selectedClass = sessionData['class_id'];
          _selectedSubject = sessionData['subject_name'];
          _selectedSubjectId = int.tryParse(sessionData['subject_id'].toString());
          
          _classroomController.text = sessionData['classroom_no'] ?? '';
          _radius = double.tryParse(sessionData['radius']?.toString() ?? '50') ?? 50.0;
          final int val = int.tryParse(sessionData['duration_minutes']?.toString() ?? '15') ?? 15;
          _setupDuration = [5, 10, 15, 20, 30, 45, 60, 90].contains(val) ? val : 15;
          _activeDuration = val;
          _markingMode = sessionData['marking_mode'] ?? 'Strict';
          _selectedSemester = int.tryParse(sessionData['semester']?.toString() ?? '1') ?? 1;
          
          _sessionEndTime = accurateLocalEndTime;
          _remainingTime = remaining;
        });
        
        _startLocationUpdates();
        _startAttendancePolling();
        _startCountdownTimer();
      }
    }
    setState(() => _isLoading = false);
  }

  void _endSessionLocallyOnly() {
    setState(() {
      _isSessionActive = false;
      _currentSessionId = null;
      _locationUpdateTimer?.cancel();
      _attendanceRefreshTimer?.cancel();
      _countdownTimer?.cancel();
    });
  }

  Future<void> _loadTeacherData() async {
    final prefs = await SharedPreferences.getInstance();
    final String userIdStr = prefs.getString("studentId") ?? "0";
    final int userId = int.tryParse(userIdStr) ?? 0;
    
    try {
      final result = await _attendanceService.getTeacherContext(userId);
      if (result['success'] == true) {
        setState(() {
          _subjects = result['data'] ?? [];
          _systemClasses = List<String>.from(result['all_classes'] ?? []);
          _isLoadingSubjects = false;
        });
        // Pre-initialize available classes with all system classes if no subject is selected yet
        _updateAvailableClasses(_selectedSubjectId);
      } else {
        setState(() => _isLoadingSubjects = false);
      }
    } catch (e) {
      setState(() => _isLoadingSubjects = false);
    }
  }

  void _updateAvailableClasses(int? subjectId) {
    List<String> classes = [];
    
    if (subjectId != null && subjectId != -1) {
      final matching = _subjects.where((s) => 
        int.parse(s['subject_id'].toString()) == subjectId && 
        int.parse(s['semester'].toString()) == _selectedSemester
      );
      classes = matching.map((s) => s['class_id'].toString().trim().toUpperCase()).toSet().toList();
    }
    
    // If no subject-specific classes found, fall back to global system classes
    if (classes.isEmpty) {
      classes = _systemClasses;
    }
    
    setState(() {
      _availableClasses = classes;
      if (_selectedClass != null && !classes.contains(_selectedClass) && _selectedClass != "ADD_NEW") {
        _selectedClass = null; // Reset if invalid for new context
      }
      if (_selectedClass == null && classes.isNotEmpty) {
        _selectedClass = classes.first;
      }
    });
  }

  Future<void> _startSession() async {
    debugPrint("🚀 LiveAttendance: Start Session button clicked");
    
    if (_selectedSubjectId == null || _selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select subject and class")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      Position? position;
      
      // 1. Get Location (Only mandatory for Strict mode)
      bool needsLocation = _markingMode == 'Strict';
      
      try {
        debugPrint("📍 LiveAttendance: Checking GPS status...");
        
        // 1. Check if location service is enabled
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled && needsLocation) {
          _showErrorDialog("Location Service Disabled", "Please enable GPS/Location in your phone settings to use Strict mode.");
          return;
        }

        // 2. Check permissions
        LocationPermission permission = await Geolocator.checkPermission();
        
        if (permission == LocationPermission.denied) {
          if (needsLocation) {
            permission = await Geolocator.requestPermission();
            if (permission == LocationPermission.denied) {
              _showErrorDialog("Permission Denied", "Location permission is required for Strict mode.");
              return;
            }
          }
        }

        if (permission == LocationPermission.deniedForever && needsLocation) {
          _showErrorDialog("Permission Error", "Location permissions are permanently denied. Please enable them in App Settings to use Strict mode.");
          return;
        }

        if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
          debugPrint("📍 LiveAttendance: Fetching current position...");
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 15),
          );
        } else if (needsLocation) {
          _showErrorDialog("Location Required", "Strict mode requires GPS permissions. Please enable them or use Relaxed mode.");
          return;
        }
      } catch (e) {
        debugPrint("📍 LiveAttendance: GPS Error: $e");
        if (needsLocation) {
          _showErrorDialog("GPS Error", "Failed to get location: $e. Ensure GPS is on and signal is available.");
          return;
        }
      }

      setState(() => _currentPosition = position);
      if (position != null) {
        debugPrint("✅ LiveAttendance: Location acquired: ${position.latitude}, ${position.longitude}");
      } else {
        debugPrint("⚠️ LiveAttendance: Proceeding without location (Relaxed mode)");
      }

      // 2. Start API Session
      final prefs = await SharedPreferences.getInstance();
      final String userIdStr = prefs.getString("studentId") ?? "0";
      final int userId = int.tryParse(userIdStr) ?? 0;

      if (userId == 0) {
        _showErrorDialog("Auth Error", "Teacher session data missing. Please log out and log in again.");
        return;
      }

      final normalizedClassId = _selectedClass!.toUpperCase().trim();

      debugPrint("📡 LiveAttendance: Sending API request to start session for $normalizedClassId...");
      final result = await _attendanceService.startSession(
        userId: userId,
        subjectId: _selectedSubjectId,
        classId: normalizedClassId,
        classroomNo: _classroomController.text,
        lat: position?.latitude ?? 0.0,
        lng: position?.longitude ?? 0.0,
        radius: _radius.toInt(),
        durationMinutes: _setupDuration,
        markingMode: _markingMode,
        semester: _selectedSemester,
      );

      debugPrint("📡 LiveAttendance: API Response received");

      if (result['success'] == true) {
        // Robust ID parsing to handle both String and int types from JSON
        final int sessionId = int.tryParse(result['session_id']?.toString() ?? '') ?? 
                            (result['data'] != null ? int.tryParse(result['data']['session_id']?.toString() ?? '') ?? 0 : 0);
        
        debugPrint("📡 TeacherLiveSession: Capturing session ID: $sessionId");
        
        // 3. Update UI State IMMEDIATELY (Don't wait for Firestore broadcast)
        final serverTime = _safeParseDateTime(result['server_time'], fallback: DateTime.now());
        final endTime = _safeParseDateTime(result['end_time'], fallback: DateTime.now().add(Duration(minutes: _setupDuration)));
        
        final timeOffset = DateTime.now().difference(serverTime);
        final accurateLocalEndTime = endTime.add(timeOffset);
        
        debugPrint("⏰ Time Sync: Phone=${DateTime.now()}, Server=$serverTime, Offset=${timeOffset.inSeconds}s");
        debugPrint("🎯 End Time: Raw=$endTime, Adjusted=$accurateLocalEndTime");

        setState(() {
          _isSessionActive = true;
          _isLoading = false;
          _isExtending = false;
          _currentSessionId = sessionId;
          _sessionEndTime = accurateLocalEndTime;
          _activeDuration = _setupDuration;
          final remaining = accurateLocalEndTime.difference(DateTime.now());
          _remainingTime = remaining.isNegative ? Duration.zero : remaining;
        });

        // 4. Start necessary background tasks
        _startLocationUpdates();
        _startAttendancePolling();
        _startCountdownTimer();

        // 5. Broadcast to Firestore in the background (Non-blocking)
        unawaited(_broadcastToFirestore(sessionId, userId, position));

        // 6. Success Signaling
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 500);
        }
        
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Session Started Successfully!"), 
          backgroundColor: Colors.green
        ));
        return; // Success path completed
      } else {
        debugPrint("❌ LiveAttendance: Backend error: ${result['message']}");
        _showErrorDialog("Session Error", result['message'] ?? "Server rejected session start.");
      }
    } catch (e) {
      debugPrint("❌ LiveAttendance: Unexpected error: $e");
      _showErrorDialog("Critical Error", "Failed to start session: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }

  }


  void _showErrorDialog(String title, String message) {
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

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sessionEndTime == null) return;
      final remaining = _sessionEndTime!.difference(DateTime.now());
      if (remaining.isNegative) {
        timer.cancel();
        setState(() => _remainingTime = Duration.zero);
        debugPrint("⏳ Timer: Session expired naturally");
        _endSessionLocallyOnly();
      } else {
        setState(() => _remainingTime = remaining);
      }
    });
  }

  Future<void> _extendSession(int minutes) async {
    if (_currentSessionId == null || _isExtending) return;
    
    // Check global safety cap (60 mins total)
    const int systemMax = 60;
    final currentTotal = _activeDuration + minutes;
    if (currentTotal > systemMax) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Maximum session limit reached ($systemMax min). Safety cap enforced."),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    setState(() => _isExtending = true);
    
    try {
      debugPrint("📡 TeacherLiveSession: Extending session $minutes min for ID: $_currentSessionId");
      final result = await _attendanceService.extendSession(_currentSessionId!, minutes);
      
      if (result['success'] == true) {
        final serverTime = _safeParseDateTime(result['server_time'], fallback: DateTime.now());
        final endTime = _safeParseDateTime(result['end_time'], fallback: DateTime.now().add(Duration(minutes: minutes)));
        
        final timeOffset = DateTime.now().difference(serverTime);
        final accurateLocalEndTime = endTime.add(timeOffset);
        
        debugPrint("🔄 Extension Sync: Offset=${timeOffset.inSeconds}s, NewEnd=$accurateLocalEndTime");

        setState(() {
          _isSessionActive = true; 
          _activeDuration = currentTotal;
          _sessionEndTime = accurateLocalEndTime;
          
          final newRemaining = _sessionEndTime!.difference(DateTime.now());
          // Safety: If somehow calculated as negative but DB just extended, assume at least the extended minutes
          _remainingTime = newRemaining.isNegative ? Duration(minutes: minutes) : newRemaining;
        });
        
        // Update Firestore so students get instant bump
        unawaited(FirebaseFirestore.instance.collection('live_sessions').doc(_currentSessionId.toString()).update({
          'duration_minutes': currentTotal,
        }).catchError((e) => debugPrint("Error updating Firestore extension: $e")));
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Session extended by $minutes min"),
          backgroundColor: Colors.blue,
        ));
      } else {
        throw result['message'] ?? "Server rejected extension";
      }
    } catch (e) {
      debugPrint("❌ Extension Error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Extension failed: $e"),
        backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _isExtending = false);
    }
  }

  void _startLocationUpdates() {
    // Requirements: Update every 30 mins, but for real-time engagement in UI, 
    // maybe we can do more frequent UI updates and 30-min backend updates.
    // User specifically said: "update every 30 min. (from 8:30 a.m ... to 6:30 p.m)"
    
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 30), (timer) async {
      if (!_isSessionActive) return;

      // Check time constraint
      final now = DateTime.now();
      final startTime = DateTime(now.year, now.month, now.day, 8, 30);
      final endTime = DateTime(now.year, now.month, now.day, 18, 30);

      if (now.isAfter(startTime) && now.isBefore(endTime)) {
        Position position = await Geolocator.getCurrentPosition();
        await _attendanceService.updateLocation(
          sessionId: _currentSessionId!,
          lat: position.latitude,
          lng: position.longitude,
        );
      }
    });
  }

  void _startAttendancePolling() {
    _attendanceRefreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!_isSessionActive || _currentSessionId == null) return;
      final details = await _attendanceService.getSessionDetails(_currentSessionId!);
      if (details['success'] == true) {
        setState(() {
          _attendanceList = details['data']['attendance'];
        });
      }
    });
  }

  Future<void> _endSession() async {
    if (_currentSessionId != null) {
      try {
        await _attendanceService.endSession(_currentSessionId!);
        // Deactivate in Firestore too
        await FirebaseFirestore.instance.collection('live_sessions').doc(_currentSessionId.toString()).update({
          'is_active': false,
        });
      } catch (e) {
        debugPrint("Error ending session: $e");
      }
    }
    _endSessionLocallyOnly();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _attendanceRefreshTimer?.cancel();
    _countdownTimer?.cancel();
    _classroomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Live Class Session", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.white)),
        backgroundColor: isDark ? Theme.of(context).appBarTheme.backgroundColor : const Color(0xFF1A237E),
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isSessionActive ? _buildActiveSessionView(isDark) : _buildSetupView(isDark),
    );
  }

  Widget _buildSetupView(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SessionInfoCard(
            isDark: isDark, 
            selectedClass: _selectedClass, 
          ),
          const SizedBox(height: 32),
          Text("Session Configuration", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.indigo.shade300 : const Color(0xFF1A237E))),
          const SizedBox(height: 16),
          _buildDropdownLabel("Select Subject", isDark),
          _buildSubjectDropdown(isDark),
          const SizedBox(height: 20),
          _buildDropdownLabel("Select Semester", isDark),
          _buildSemesterDropdown(isDark),
          const SizedBox(height: 20),
          _buildDropdownLabel("Select Class/Section", isDark),
          _buildClassDropdown(isDark),
          const SizedBox(height: 20),
          _buildTextField("Classroom No.", _classroomController, Icons.room, isDark),
          const SizedBox(height: 20),
          _buildRadiusSlider(isDark),
          const SizedBox(height: 20),
          MarkingModeToggle(
            isDark: isDark, 
            currentMode: _markingMode, 
            onModeChanged: (mode) => setState(() => _markingMode = mode)
          ),
          const SizedBox(height: 20),
          _buildDurationPicker(isDark),
          const SizedBox(height: 40),
          _buildStartButton(),
        ],
      ),
    );
  }


  Widget _buildDropdownLabel(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black54)),
    );
  }

  Widget _buildSubjectDropdown(bool isDark) {
    // Group subjects by ID for unique display (Filtered by Semester)
    final Map<int, String> uniqueSubjects = {};
    for (var s in _subjects) {
      final id = int.tryParse(s['subject_id'].toString()) ?? 0;
      final sem = int.tryParse(s['semester']?.toString() ?? '1') ?? 1;
      if (id != 0 && sem == _selectedSemester) {
        uniqueSubjects[id] = "${s['name']} (${s['code']})";
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: _selectedSubjectId,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Choose Subject", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
          items: [
            ...uniqueSubjects.entries.map((e) => DropdownMenuItem<int>(
              value: e.key, 
              child: Text(e.value)
            )),
          ],
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedSubjectId = val;
                _selectedSubject = uniqueSubjects[val];
              });
              _updateAvailableClasses(val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSemesterDropdown(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: _selectedSemester,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem<int>(
            value: s,
            child: Text("Semester $s"),
          )).toList(),
          onChanged: (val) {
            setState(() {
              _selectedSemester = val ?? 1;
            });
            _updateAvailableClasses(_selectedSubjectId);
          },
        ),
      ),
    );
  }

  Widget _buildClassDropdown(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _selectedClass,
          dropdownColor: Theme.of(context).cardColor,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          hint: Text("Choose Class", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38)),
          items: [
            ..._availableClasses.map((c) => DropdownMenuItem<String>(value: c, child: Text(c))),
          ],
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedClass = val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, bool isDark) {
    return TextField(
      controller: controller,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
        prefixIcon: Icon(icon, color: Colors.indigo),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildRadiusSlider(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Geofence Radius", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            Text("${_radius.toInt()}m", style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: _radius,
          min: 10,
          max: 200,
          divisions: 19,
          activeColor: Colors.indigo,
          onChanged: (val) => setState(() => _radius = val),
        ),
      ],
    );
  }

  Widget _buildDurationPicker(bool isDark) {
    final durations = [5, 10, 15, 20, 30, 45, 60, 90];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Session Duration", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              isExpanded: true,
              value: _setupDuration,
              dropdownColor: Theme.of(context).cardColor,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              items: durations.map((d) => DropdownMenuItem<int>(
                value: d,
                child: Text("$d Minutes"),
              )).toList(),
              onChanged: (val) => setState(() => _setupDuration = val ?? 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _startSession,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1A237E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 4,
        ),
        child: _isLoading 
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text("START LIVE SESSION", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.2)),
      ),
    );
  }

  Widget _buildActiveSessionView(bool isDark) {
    return Column(
      children: [
        ActiveSessionHeader(
          isDark: isDark,
          selectedSubject: _selectedSubject,
          selectedClass: _selectedClass,
          remainingTime: _remainingTime,
          formattedTime: _formatDuration(_remainingTime),
          extensionControls: ExtensionControls(
            isExtending: _isExtending,
            onExtend2: () => _extendSession(2),
            onExtend5: () => _extendSession(5),
          ),
        ),
        Expanded(
          child: AttendanceListView(
            isDark: isDark,
            attendanceList: _attendanceList,
            onDelete: (studentId) => _deleteAttendance(studentId),
          ),
        ),
        EndSessionButton(onPressed: _endSession),
      ],
    );
  }

  Future<void> _deleteAttendance(String studentId) async {
    if (_currentSessionId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove Attendance?"),
        content: const Text("Are you sure you want to remove this student's attendance? They will need to mark it again if they are actually present."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Remove")
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final result = await _attendanceService.deleteAttendance(_currentSessionId!, studentId);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Attendance record removed"),
          backgroundColor: Colors.green,
        ));
        // Refresh list immediately
        final details = await _attendanceService.getSessionDetails(_currentSessionId!);
        if (details['success'] == true) {
          setState(() {
            _attendanceList = details['data']['attendance'];
          });
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Error: ${result['message']}"),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Failed to remove attendance: $e"),
        backgroundColor: Colors.red,
      ));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _formatDuration(Duration d) {
    String minutes = d.inMinutes.toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  DateTime _safeParseDateTime(dynamic value, {required DateTime fallback}) {
    if (value == null) return fallback;
    try {
      if (value is String) {
        return DateTime.tryParse(value) ?? fallback;
      }
      return fallback;
    } catch (e) {
      debugPrint("⚠️ Date Parsing Error: $e");
      return fallback;
    }
  }

  Future<void> _broadcastToFirestore(int sessionId, int userId, Position? position) async {
    try {
      debugPrint("🔥 LiveAttendance: Broadcasting to Firestore (async)...");
      final normalizedClassId = _selectedClass!.toUpperCase().trim();
      
      await FirebaseFirestore.instance.collection('live_sessions').doc(sessionId.toString()).set({
        'id': sessionId,
        'teacher_id': userId,
        'subject_id': _selectedSubjectId,
        'subject_name': _selectedSubject,
        'class_id': normalizedClassId,
        'classroom_no': _classroomController.text,
        'latitude': position?.latitude ?? 0.0,
        'longitude': position?.longitude ?? 0.0,
        'radius': _radius.toInt(),
        'duration_minutes': _setupDuration,
        'marking_mode': _markingMode,
        'start_time': FieldValue.serverTimestamp(),
        'is_active': true,
      }).timeout(const Duration(seconds: 10));
      debugPrint("✅ LiveAttendance: Firestore broadcast completed");
    } catch (e) {
      debugPrint("⚠️ LiveAttendance: Firestore background broadcast error: $e");
    }
  }
}

