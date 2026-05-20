import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../services/smart_api_service.dart';
import '../../config/app_config.dart';
import 'dart:convert';
import 'assign_marks_screen.dart';

class MarksHistoryScreen extends StatefulWidget {
  const MarksHistoryScreen({super.key});

  @override
  _MarksHistoryScreenState createState() => _MarksHistoryScreenState();
}

class _MarksHistoryScreenState extends State<MarksHistoryScreen> {
  final SmartApiService _apiService = SmartApiService();
  List<dynamic> _history = [];
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final res = await _apiService.get("${AppConfig.teacherMarksHistory}?date=$dateStr");
      final data = json.decode(res.body);

      if (data['status'] == 'success') {
        setState(() {
          _history = data['data'];
          _isLoading = false;
        });
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
      }
    }
  }

  Future<void> _deleteAssignment(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Record?"),
        content: const Text("This will permanently remove all marks for this assignment. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final res = await _apiService.post(AppConfig.teacherMarksDelete, {'id': id});
      final data = json.decode(res.body);

      if (data['status'] == 'success') {
        _fetchHistory();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Record deleted successfully"), backgroundColor: Colors.green));
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to delete: $e"), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.indigo,
              onPrimary: Colors.white,
              onSurface: Colors.indigo.shade900,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _fetchHistory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Marks History", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.indigo,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: _pickDate,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(isDark),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
              : _history.isEmpty
                ? _buildEmptyState(isDark)
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _history.length,
                    itemBuilder: (context, index) {
                      final item = _history[index];
                      return _buildHistoryCard(item, isDark);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Showing records for:", style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey)),
              Text(
                DateFormat('MMMM dd, yyyy').format(_selectedDate),
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.indigo),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.edit_calendar, size: 18),
            label: const Text("Change"),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.indigo,
              side: const BorderSide(color: Colors.indigo),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(dynamic item, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: Colors.indigo.withOpacity(0.1),
              child: Row(
                children: [
                  const Icon(Icons.assignment, size: 18, color: Colors.indigo),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item['title'] ?? 'Class Assessment',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.indigo),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.indigo, borderRadius: BorderRadius.circular(8)),
                    child: Text(
                      "${item['student_count']} Students",
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildDetailRow(Icons.book_outlined, "Subject", item['subject_name'] ?? 'N/A', isDark),
                  const SizedBox(height: 12),
                  _buildDetailRow(Icons.class_outlined, "Class", item['class_id'] ?? 'N/A', isDark),
                  const SizedBox(height: 12),
                  _buildDetailRow(Icons.score_outlined, "Max Marks", "${item['max_marks']}", isDark),
                  const Divider(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () {
                             Navigator.push(
                              context, 
                              MaterialPageRoute(builder: (context) => AssignMarksScreen(
                                editAssignmentId: int.parse(item['id'].toString()),
                                initialSubject: {
                                  'id': item['subject_id'],
                                  'name': item['subject_name'],
                                  'class_id': item['class_id']
                                },
                                initialTitle: item['title'],
                                initialMaxMarks: item['max_marks'].toString(),
                                initialDate: DateTime.parse(item['due_date']),
                              ))
                            ).then((_) => _fetchHistory());
                          },
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text("Edit Marks"),
                          style: TextButton.styleFrom(foregroundColor: Colors.blue),
                        ),
                      ),
                      Container(height: 20, width: 1, color: isDark ? Colors.white10 : Colors.grey.shade200),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => _deleteAssignment(int.parse(item['id'].toString())),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text("Delete"),
                          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 16, color: isDark ? Colors.white38 : Colors.grey),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.grey)),
        const Spacer(),
        Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87)),
      ],
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_outlined, size: 80, color: isDark ? Colors.white10 : Colors.grey.shade200),
          const SizedBox(height: 16),
          Text(
            "No records found for this date",
            style: TextStyle(fontSize: 16, color: isDark ? Colors.white38 : Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _pickDate,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text("Choose Another Date"),
          ),
        ],
      ),
    );
  }
}
