import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/enhanced_attendance_service.dart';

class StudentAttendanceHistoryScreen extends StatefulWidget {
  const StudentAttendanceHistoryScreen({super.key});

  @override
  State<StudentAttendanceHistoryScreen> createState() => _StudentAttendanceHistoryScreenState();
}

class _StudentAttendanceHistoryScreenState extends State<StudentAttendanceHistoryScreen> {
  final EnhancedAttendanceService _attendanceService = EnhancedAttendanceService();
  bool _isLoading = true;
  List<dynamic> _records = [];
  
  // Filters
  int? _selectedSemester;
  int? _selectedSubjectId;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _loadInitialFilter();
  }

  Future<void> _loadInitialFilter() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedSemester = prefs.getInt("userSemester") ?? 1;
    });
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    try {
      final data = await _attendanceService.getStudentHistory(
        semester: _selectedSemester,
        subjectId: _selectedSubjectId,
        startDate: _selectedDateRange?.start != null ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.start) : null,
        endDate: _selectedDateRange?.end != null ? DateFormat('yyyy-MM-dd').format(_selectedDateRange!.end) : null,
      );
      setState(() {
        _records = data;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error fetching history: $e")));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("My Attendance Records", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: () => _showFilterBottomSheet(),
          )
        ],
      ),
      body: Column(
        children: [
          _buildFilterStatus(),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _records.isEmpty 
                ? _buildEmptyState()
                : _buildRecordsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterStatus() {
    if (_selectedSemester == null && _selectedSubjectId == null && _selectedDateRange == null) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (_selectedSemester != null)
              _buildFilterChip("Semester $_selectedSemester", () => setState(() { _selectedSemester = null; _fetchHistory(); })),
            if (_selectedDateRange != null)
              _buildFilterChip(
                "${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}", 
                () => setState(() { _selectedDateRange = null; _fetchHistory(); })
              ),
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedSemester = null;
                  _selectedSubjectId = null;
                  _selectedDateRange = null;
                });
                _fetchHistory();
              },
              child: const Text("Clear All"),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onDeleted) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Chip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onDeleted: onDeleted,
        backgroundColor: Colors.indigo.shade50,
        deleteIconColor: Colors.indigo,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("No records found", style: GoogleFonts.inter(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildRecordsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _records.length,
      itemBuilder: (context, index) {
        final record = _records[index];
        final String status = record['status'] ?? 'Absent';
        final bool isPresent = status == 'Present' || status == 'Late';
        final String sessionType = record['session_type'] ?? 'Regular';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: _getStatusColor(status),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text("${record['subject_name']} (Sem ${record['session_semester'] ?? '?'})", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(width: 8),
                        if (sessionType != 'Regular')
                        _buildSessionBadge(sessionType),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(record['teacher_name'] ?? "Teacher", style: GoogleFonts.inter(color: Colors.grey, fontSize: 13)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    DateFormat('MMM dd, yyyy').format(DateTime.parse(record['date'])),
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    record['time_slot'] ?? "",
                    style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade400),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      status == 'Late' ? "PRESENT (LATE)" : status.toUpperCase(),
                      style: GoogleFonts.inter(color: _getStatusColor(status), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'Present') return Colors.green;
    if (status == 'Late') return Colors.orange;
    return Colors.red;
  }

  Widget _buildSessionBadge(String type) {
    Color color = Colors.blue;
    if (type == 'Mass Bunk') color = Colors.purple;
    if (type == 'Holiday') color = Colors.amber;
    if (type == 'Exam' || type == 'Viva') color = Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        type.toUpperCase(),
        style: GoogleFonts.inter(color: color, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Filter Attendance", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  Text("Semester", style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey)),
                  const SizedBox(height: 12),
                  Row(
                    children: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => GestureDetector(
                      onTap: () => setModalState(() => _selectedSemester = s),
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedSemester == s ? Colors.indigo : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text("$s", style: TextStyle(color: _selectedSemester == s ? Colors.white : Colors.black87)),
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final range = await showDateRangePicker(
                            context: context,
                            initialDateRange: _selectedDateRange,
                            firstDate: DateTime(2023),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                          );
                          if (range != null) {
                            setModalState(() => _selectedDateRange = range);
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.grey.shade100, elevation: 0),
                        child: Text(
                          _selectedDateRange == null 
                            ? "Select Date Range" 
                            : "${DateFormat('MMM d, y').format(_selectedDateRange!.start)} - ${DateFormat('MMM d, y').format(_selectedDateRange!.end)}", 
                          style: const TextStyle(color: Colors.black87, fontSize: 13)
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _fetchHistory();
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("Apply Filters", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            );
          }
        );
      },
    );
  }
}
