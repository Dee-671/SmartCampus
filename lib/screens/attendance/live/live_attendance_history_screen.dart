import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/live_attendance_service.dart';

class LiveAttendanceHistoryScreen extends StatefulWidget {
  const LiveAttendanceHistoryScreen({super.key});

  @override
  State<LiveAttendanceHistoryScreen> createState() => _LiveAttendanceHistoryScreenState();
}

class _LiveAttendanceHistoryScreenState extends State<LiveAttendanceHistoryScreen> {
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  List<dynamic> _history = [];
  bool _isLoading = true;
  String? _userRole;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString("userRole")?.toLowerCase() ?? "student";
    final id = prefs.getString("studentId") ?? "";
    final savedSem = prefs.getInt("userSemester") ?? 1;

    setState(() {
      _userRole = role;
      _userId = id;
      _selectedSemester = _selectedSemester ?? savedSem;
      _isLoading = true;
    });

    try {
      if (role == 'teacher' || role == 'admin') {
        _history = await _attendanceService.getTeacherHistory(int.parse(id), semester: _selectedSemester);
      } else {
        _history = await _attendanceService.getStudentHistory(id, semester: _selectedSemester);
      }
    } catch (e) {
      _history = [];
    }

    setState(() => _isLoading = false);
  }

  int? _selectedSemester;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      appBar: AppBar(
        title: const Text("Live History", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF3F51B5),
        elevation: 0,
        centerTitle: true,
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.filter_alt, color: Colors.white),
            onSelected: (sem) {
              setState(() {
                _selectedSemester = sem;
                _loadHistory();
              });
            },
            itemBuilder: (context) => [1, 2, 3, 4, 5, 6, 7, 8].map((s) => PopupMenuItem(
              value: s,
              child: Text("Semester $s"),
            )).toList(),
          )
        ],
      ),
      body: Column(
        children: [
          if (_selectedSemester != null)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: Colors.indigo.shade50,
              width: double.infinity,
              child: Text(
                "Showing records for Semester $_selectedSemester",
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.indigo),
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: _isLoading ? const Center(child: CircularProgressIndicator()) : _buildHistoryList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    if (_history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_toggle_off, size: 70, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text("No records found", style: TextStyle(color: Colors.grey, fontSize: 16)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final item = _history[index];
        return _userRole == 'teacher' 
            ? _buildTeacherHistoryCard(item) 
            : _buildStudentHistoryCard(item);
      },
    );
  }

  Widget _buildStudentHistoryCard(Map<String, dynamic> item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.check_circle, color: Colors.green),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['subject_name'] ?? "Subject", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text("Teacher: ${item['teacher_name']}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.access_time, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(item['timestamp'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                      _buildStudentBadge(item['verification_type'] ?? 'GPS'),
                    ],
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${(double.tryParse(item['distance'].toString()) ?? 0.0).toStringAsFixed(2)}m", 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text("Distance", style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherHistoryCard(Map<String, dynamic> item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: ExpansionTile(
        title: Text(item['subject_name'] ?? "Subject", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Class: ${item['class_id']} • Attendees: ${item['total_attendance']}"),
        leading: const Icon(Icons.assignment, color: Colors.indigo),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _historyDetailRow("Classroom:", item['classroom_no'] ?? "N/A"),
                _historyDetailRow("Start Time:", item['start_time']),
                _historyDetailRow("End Time:", item['end_time'] ?? "Auto-closed"),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => _viewSessionDetails(item['id']),
                  child: const Text("View Full Attendee List", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
        ],
      ),
    );
  }

  void _viewSessionDetails(dynamic sessionId) async {
    final details = await _attendanceService.getSessionDetails(int.parse(sessionId.toString()));
    if (details['success'] == true) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _buildSessionDetailsSheet(details['data']),
      );
    }
  }

  Widget _buildSessionDetailsSheet(Map<String, dynamic> data) {
    final attendees = data['attendance'] as List;
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      child: Column(
        children: [
          Container(
            width: 50,
            height: 5,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)),
          ),
          Text("${data['session']['subject_name']} - ${data['session']['class_id']}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text("Attendee List", style: TextStyle(color: Colors.grey)),
          const Divider(),
          Expanded(
            child: attendees.isEmpty 
                ? const Center(child: Text("No one attended this session."))
                : ListView.builder(
                    itemCount: attendees.length,
                    itemBuilder: (context, index) {
                      final a = attendees[index];
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(a['student_name']),
                        subtitle: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            Text("Time: ${a['timestamp']}", style: const TextStyle(fontSize: 10)),
                            _buildTeacherBadge(a['verification_type'] ?? 'GPS'),
                          ],
                        ),
                        trailing: Text(
                          "${(double.tryParse(a['distance'].toString()) ?? 0.0).toStringAsFixed(2)}m", 
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentBadge(String type) {
    bool isLimited = type != 'GPS';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: (isLimited ? Colors.orange : Colors.green).withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(
        isLimited ? "Marked (Limited)" : "Present (Verified)",
        style: TextStyle(color: isLimited ? Colors.orange : Colors.green, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTeacherBadge(String type) {
    Color color = Colors.green;
    String label = "GPS Verified";
    IconData icon = Icons.location_on;

    if (type == 'TIME') {
      color = Colors.orange;
      label = "Time-only";
      icon = Icons.timer;
    } else if (type == 'MANUAL') {
      color = Colors.blue;
      label = "Manual";
      icon = Icons.edit;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 2),
        Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
