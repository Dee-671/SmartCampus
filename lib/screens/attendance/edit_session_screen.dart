import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/enhanced_attendance_service.dart';

class EditSessionScreen extends StatefulWidget {
  final int sessionId;
  final String source;
  const EditSessionScreen({super.key, required this.sessionId, required this.source});

  @override
  State<EditSessionScreen> createState() => _EditSessionScreenState();
}

class _EditSessionScreenState extends State<EditSessionScreen> {
  final EnhancedAttendanceService _attendanceService = EnhancedAttendanceService();
  bool _isLoading = true;
  Map<String, dynamic>? _sessionData;
  List<dynamic> _studentRecords = [];

  @override
  void initState() {
    super.initState();
    _fetchSessionDetails();
  }

  Future<void> _fetchSessionDetails() async {
    setState(() => _isLoading = true);
    try {
      final data = await _attendanceService.getSessionDetails(widget.sessionId, source: widget.source);
      if (data != null) {
        setState(() {
          _sessionData = data['session'];
          _studentRecords = List.from(data['attendance']); // Copy for editing
          _isLoading = false;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateAttendance() async {
    setState(() => _isLoading = true);
    try {
      final result = await _attendanceService.updateSession(
        sessionId: widget.sessionId,
        source: widget.source,
        records: _studentRecords.map((s) => {
          'student_id': s['student_id'],
          'status': s['status']
        }).toList(),
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Attendance updated successfully"), backgroundColor: Colors.green));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? "Update failed"), backgroundColor: Colors.redAccent));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Edit Session Records", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          if (_sessionData != null)
          TextButton(
            onPressed: () {
              bool allPresent = _studentRecords.any((s) => s['status'] == 'Absent');
              setState(() {
                for (var s in _studentRecords) {
                  s['status'] = allPresent ? 'Present' : 'Absent';
                }
              });
            },
            child: const Text("Bulk Toggle"),
          )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildStudentList()),
              _buildFooter(),
            ],
          ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Row(
        children: [
          CircleAvatar(backgroundColor: Colors.indigo.shade50, child: const Icon(Icons.info_outline, color: Colors.indigo)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_sessionData?['subject_name'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text("${_sessionData?['class_id']} • ${_sessionData?['date']}", style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStudentList() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _studentRecords.length,
      itemBuilder: (context, index) {
        final record = _studentRecords[index];
        final bool isPresent = record['status'] == 'Present';
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: Colors.grey.shade100, child: Text("${index + 1}", style: const TextStyle(fontSize: 12))),
            title: Text(record['student_name'] ?? "Student", style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text("ID: ${record['student_id']}"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ActionChip(
                  label: Text(record['status'], style: TextStyle(color: isPresent ? Colors.green : Colors.red, fontWeight: FontWeight.bold, fontSize: 11)),
                  backgroundColor: (isPresent ? Colors.green : Colors.red).withOpacity(0.1),
                  onPressed: () {
                    setState(() {
                      _studentRecords[index]['status'] = isPresent ? 'Absent' : 'Present';
                    });
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))]),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: _updateAttendance,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
          child: const Text("Save Changes", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      ),
    );
  }
}
