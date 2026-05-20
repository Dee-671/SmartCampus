import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/datesheet_model.dart';
import '../../services/datesheet_service.dart';
import 'package:intl/intl.dart';

class ManageDateSheetScreen extends StatefulWidget {
  const ManageDateSheetScreen({super.key});

  @override
  State<ManageDateSheetScreen> createState() => _ManageDateSheetScreenState();
}

class _ManageDateSheetScreenState extends State<ManageDateSheetScreen> {
  final DateSheetService _service = DateSheetService();
  List<DateSheetModel> _dateSheets = [];
  List<dynamic> _classes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final data = await _service.fetchDateSheets();
    final c = await _service.fetchClasses();
    setState(() {
      _dateSheets = data;
      _classes = c;
      _isLoading = false;
    });
  }

  void _showCreateDialog() {
    String? selectedCourse;
    String? selectedSem;
    String? selectedYear = "2026";
    String? selectedType = "End Semester";
    String? selectedClassId = "N/A";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Create Date Sheet"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _classes.any((c) => c['class_name'] == selectedCourse) ? selectedCourse : null,
                  decoration: const InputDecoration(labelText: "Course/Class"),
                  items: _classes.map((c) => DropdownMenuItem<String>(
                    value: c['class_name'].toString(),
                    child: Text(c['class_name'].toString()),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedCourse = val),
                ),
                DropdownButtonFormField<String>(
                  value: selectedSem,
                  decoration: const InputDecoration(labelText: "Semester"),
                  items: ["1", "2", "3", "4", "5", "6", "7", "8"].map((s) => DropdownMenuItem<String>(
                    value: s,
                    child: Text("Semester $s"),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedSem = val),
                ),
                // Year is hardcoded to 2026
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: "Exam Type"),
                  items: ["End Semester", "Mid Semester", "Practical", "Special Exam"].map((t) => DropdownMenuItem<String>(
                    value: t,
                    child: Text(t),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedType = val),
                ),
                DropdownButtonFormField<String>(
                  value: selectedClassId,
                  decoration: const InputDecoration(labelText: "Class ID (Optional)"),
                  items: ["N/A", ..._classes.map((c) => c['class_name'].toString())].map((c) => DropdownMenuItem<String>(
                    value: c,
                    child: Text(c),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedClassId = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                if (selectedCourse != null && selectedSem != null) {
                  final ok = await _service.createDateSheet({
                    'course': selectedCourse,
                    'semester': selectedSem,
                    'year': selectedYear,
                    'exam_type': selectedType,
                    'class_id': selectedClassId,
                  });
                  if (ok) {
                    Navigator.pop(context);
                    _fetchData();
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Course and Semester are required")));
                }
              },
              child: const Text("Create"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Date Sheet"),
        content: const Text("Are you sure you want to delete this date sheet?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await _service.delete(id);
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text("Manage Date Sheets", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? (isDark ? const Color(0xFF1E293B) : Colors.white),
          elevation: 0,
          iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
          actions: [
            IconButton(onPressed: _fetchData, icon: Icon(Icons.refresh, color: isDark ? Colors.white : Colors.black87)),
          ],
          bottom: TabBar(
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: isDark ? Colors.white38 : Colors.grey,
            indicatorColor: Theme.of(context).colorScheme.primary,
            labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
            tabs: const [
              Tab(text: "Published"),
              Tab(text: "Drafts"),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildDateSheetList(isDark, true),
                  _buildDateSheetList(isDark, false),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreateDialog,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text("Create New"),
        ),
      ),
    );
  }

  Widget _buildDateSheetList(bool isDark, bool published) {
    final filtered = _dateSheets.where((ds) => ds.isPublished == published).toList();
    
    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              published ? Icons.visibility_outlined : Icons.edit_note_outlined, 
              size: 80, 
              color: isDark ? Colors.white10 : Colors.grey.shade200
            ),
            const SizedBox(height: 16),
            Text(
              published ? "No Published Date Sheets" : "No Drafts Found", 
              style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.grey, fontSize: 18)
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (context, index) => _buildDateSheetCard(filtered[index], isDark),
    );
  }

  Widget _buildDateSheetCard(DateSheetModel ds, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DateSheetDetailsScreen(dateSheet: ds),
              ),
            ).then((_) => _fetchData());
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ds.course,
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          Text(
                            "Semester ${ds.semester} | ${ds.year}",
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: isDark ? Colors.white38 : Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusBadge(ds.isPublished, isDark),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _buildInfoChip(Icons.category_outlined, ds.examType, isDark),
                    _buildInfoChip(Icons.class_outlined, "Class: ${ds.classId}", isDark),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _confirmDelete(ds.id),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text("Delete"),
                      style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DateSheetDetailsScreen(dateSheet: ds),
                          ),
                        ).then((_) => _fetchData());
                      },
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text("Manage"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isPublished, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPublished 
          ? Colors.green.withOpacity(isDark ? 0.2 : 0.1) 
          : Colors.orange.withOpacity(isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isPublished ? "PUBLISHED" : "DRAFT",
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isPublished ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 16, color: isDark ? Colors.white24 : Colors.grey),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
        ),
      ],
    );
  }
}

class DateSheetDetailsScreen extends StatefulWidget {
  final DateSheetModel dateSheet;
  const DateSheetDetailsScreen({super.key, required this.dateSheet});

  @override
  State<DateSheetDetailsScreen> createState() => _DateSheetDetailsScreenState();
}

class _DateSheetDetailsScreenState extends State<DateSheetDetailsScreen> {
  final DateSheetService _service = DateSheetService();
  late DateSheetModel _ds;
  bool _isLoading = false;
  List<dynamic> _teachers = [];
  List<dynamic> _subjects = [];

  @override
  void initState() {
    super.initState();
    _ds = widget.dateSheet;
    _refresh();
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    final t = await _service.fetchTeachers();
    final s = await _service.fetchSubjects();
    if (mounted) {
      setState(() {
        _teachers = t;
        _subjects = s;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    final data = await _service.getDetails(_ds.id);
    if (data != null) {
      setState(() => _ds = data);
    }
    setState(() => _isLoading = false);
  }

  void _showEntryDialog({DateSheetEntry? entry}) {
    final isEdit = entry != null;
    final subNameCtrl = TextEditingController(text: entry?.subjectName);
    final subCodeCtrl = TextEditingController(text: entry?.subjectCode);
    final dateCtrl = TextEditingController(text: entry?.examDate);
    final startCtrl = TextEditingController(text: entry?.startTime);
    final endCtrl = TextEditingController(text: entry?.endTime);
    final roomCtrl = TextEditingController(text: entry?.room);
    
    int? selectedTeacherId = entry?.teacherId;
    String? selectedSubjectName = entry?.subjectName;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? "Edit Exam Entry" : "Add Exam Entry"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _subjects.any((s) => s['name'] == selectedSubjectName) ? selectedSubjectName : null,
                  decoration: const InputDecoration(labelText: "Select Subject"),
                  items: _subjects.map((s) => DropdownMenuItem<String>(
                    value: s['name'].toString(),
                    child: Text("${s['name']} (${s['code']})", style: const TextStyle(fontSize: 12)),
                  )).toList(),
                  onChanged: (val) {
                    setDialogState(() {
                      selectedSubjectName = val;
                      subNameCtrl.text = val!;
                      subCodeCtrl.text = _subjects.firstWhere((s) => s['name'] == val)['code'].toString();
                    });
                  },
                ),
                TextField(controller: subNameCtrl, decoration: const InputDecoration(labelText: "Subject Name (Manual)")),
                TextField(controller: subCodeCtrl, decoration: const InputDecoration(labelText: "Subject Code")),
                
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _teachers.any((t) => t['teacher_db_id'] == selectedTeacherId) ? selectedTeacherId : null,
                  decoration: const InputDecoration(labelText: "Assign Teacher"),
                  items: _teachers.map((t) => DropdownMenuItem<int>(
                    value: int.tryParse(t['teacher_db_id'].toString()),
                    child: Text(t['name'].toString(), style: const TextStyle(fontSize: 12)),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedTeacherId = val),
                ),

                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: "Exam Date", prefixIcon: Icon(Icons.calendar_today)),
                  readOnly: true,
                  onTap: () async {
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(dateCtrl.text) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtrl,
                        decoration: const InputDecoration(labelText: "Start Time", prefixIcon: Icon(Icons.access_time)),
                        readOnly: true,
                        onTap: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (picked != null) {
                            startCtrl.text = "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: endCtrl,
                        decoration: const InputDecoration(labelText: "End Time", prefixIcon: Icon(Icons.access_time)),
                        readOnly: true,
                        onTap: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (picked != null) {
                            endCtrl.text = "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
                          }
                        },
                      ),
                    ),
                  ],
                ),
                TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: "Room/Hall")),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                if (subNameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Subject name is required")));
                  return;
                }
                if (selectedTeacherId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please assign a teacher")));
                  return;
                }
                if (dateCtrl.text.trim().isEmpty || dateCtrl.text == "0000-00-00") {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Exam date is required")));
                  return;
                }
                if (startCtrl.text.trim().isEmpty || endCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Start and End times are required")));
                  return;
                }

                final payload = {
                  'date_sheet_id': _ds.id,
                  'subject_name': subNameCtrl.text,
                  'subject_code': subCodeCtrl.text,
                  'exam_date': dateCtrl.text,
                  'start_time': startCtrl.text,
                  'end_time': endCtrl.text,
                  'room': roomCtrl.text,
                  'teacher_id': selectedTeacherId,
                };

                if (isEdit) payload['id'] = entry!.id;

                final result = isEdit 
                  ? await _service.updateEntry(payload).then((ok) => ok ? {'status': 'success'} : {'status': 'error', 'message': 'Update failed'})
                  : await _service.addEntry(payload);
                
                if (result['status'] == 'success') {
                  Navigator.pop(context);
                  _refresh();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? "Error occurred")));
                }
              },
              child: Text(isEdit ? "Update" : "Add"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          "${_ds.course} - Sem ${_ds.semester}",
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? (isDark ? const Color(0xFF1E293B) : Colors.white),
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          IconButton(
            onPressed: () async {
              final logs = await _service.fetchLogs(_ds.id);
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: Theme.of(context).cardColor,
                  title: Text("Audit Logs", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: logs.isEmpty 
                      ? Text("No changes logged yet", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey))
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: logs.length,
                          itemBuilder: (context, i) {
                            final log = logs[i];
                            return ListTile(
                              title: Text(
                                "${log['action']} by ${log['performer_name']}",
                                style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.black87),
                              ),
                              subtitle: Text(
                                "${log['details']}\n${log['created_at']}",
                                style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : Colors.grey),
                              ),
                              isThreeLine: true,
                            );
                          },
                        ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text("Clear History?"),
                            content: const Text("Are you sure you want to delete all audit logs for this date sheet?"),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text("Clear All", style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          final ok = await _service.clearLogs(_ds.id);
                          if (ok) {
                            if (mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("History cleared")));
                            }
                          }
                        }
                      },
                      child: const Text("Clear All", style: TextStyle(color: Colors.redAccent)),
                    ),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
                  ],
                ),
              );
            },
            icon: Icon(Icons.history_toggle_off, color: isDark ? Colors.white70 : Colors.black54),
            tooltip: "Audit Logs",
          ),
          IconButton(
            onPressed: () async {
              final ok = await _service.publish(_ds.id, !_ds.isPublished);
              if (ok) _refresh();
            },
            icon: Icon(_ds.isPublished ? Icons.visibility_off : Icons.visibility, color: Theme.of(context).colorScheme.primary),
            tooltip: _ds.isPublished ? "Unpublish" : "Publish",
          ),
          IconButton(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Delete Date Sheet?"),
                  content: const Text("This action cannot be undone."),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete", style: TextStyle(color: Colors.red))),
                  ],
                ),
              );
              if (confirm == true) {
                final ok = await _service.delete(_ds.id);
                if (ok) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: (_ds.entries == null || _ds.entries!.isEmpty)
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.note_add_outlined, size: 64, color: isDark ? Colors.white10 : Colors.grey.shade200),
                              const SizedBox(height: 16),
                              Text("No exams added yet", style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.grey)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _ds.entries!.length,
                          itemBuilder: (context, index) {
                            final entry = _ds.entries![index];
                            return _buildEntryCard(entry, isDark);
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEntryCard(DateSheetEntry entry, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.subjectName,
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${entry.subjectCode} • Room: ${entry.room}",
                    style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade600, fontSize: 12),
                  ),
                  Text(
                    "Assigned: ${entry.teacherName}",
                    style: TextStyle(color: Theme.of(context).colorScheme.primary.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today, size: 14, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            entry.examDate,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.black87),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.access_time, size: 14, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            "${entry.startTime} - ${entry.endTime}",
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.black87),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _showEntryDialog(entry: entry),
                  icon: Icon(Icons.edit_outlined, size: 20, color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
                ),
                IconButton(
                  onPressed: () async {
                    final ok = await _service.deleteEntry(entry.id);
                    if (ok) _refresh();
                  },
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
