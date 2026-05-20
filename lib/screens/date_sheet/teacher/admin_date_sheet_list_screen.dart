import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/date_sheet_model.dart';
import '../../../services/date_sheet_service.dart';
import '../../../services/live_attendance_service.dart';
import 'date_sheet_editor_screen.dart';

class AdminDateSheetListScreen extends StatefulWidget {
  const AdminDateSheetListScreen({super.key});

  @override
  State<AdminDateSheetListScreen> createState() => _AdminDateSheetListScreenState();
}

class _AdminDateSheetListScreenState extends State<AdminDateSheetListScreen> {
  final DateSheetService _service = DateSheetService();
  final LiveAttendanceService _attendanceService = LiveAttendanceService();
  late Future<List<DateSheet>> _dateSheetsFuture;
  List<String> _classes = ['BCA-1', 'BCA-2', 'BCA-3', 'MCA-1', 'MCA-2'];

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _refresh();
  }

  Future<void> _loadClasses() async {
    final prefs = await SharedPreferences.getInstance();
    final String userIdStr = prefs.getString("studentId") ?? "0";
    final int userId = int.tryParse(userIdStr) ?? 0;
    
    final res = await _attendanceService.getTeacherContext(userId);
    if (res['success'] == true) {
      if (mounted) {
        setState(() {
          _classes = List<String>.from(res['all_classes'] ?? _classes).toSet().toList();
          _classes.sort();
        });
      }
    }
  }

  void _refresh() {
    print("Refreshing Date Sheets...");
    setState(() {
      _dateSheetsFuture = _service.fetchDateSheets();
    });
    _dateSheetsFuture.then((list) {
      print("Fetched ${list.length} date sheets");
    }).catchError((e) {
      print("Fetch Error: $e");
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Date Sheet Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.white)),
        backgroundColor: isDark ? Theme.of(context).appBarTheme.backgroundColor : Colors.indigo.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<DateSheet>>(
        future: _dateSheetsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString(), isDark);
          }
          
          final dateSheets = snapshot.data ?? [];
          
          if (dateSheets.isEmpty) return _buildEmptyState(isDark);
          
          return _buildListView(dateSheets, isDark);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNewDateSheet(context),
        label: const Text('New Date Sheet', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.indigo.shade700,
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(title.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? color.withOpacity(0.9) : color.withOpacity(0.8), letterSpacing: 1.1)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 80, color: isDark ? Colors.white10 : Colors.indigo.shade100),
            const SizedBox(height: 24),
            Text('No Date Sheets Found', style: TextStyle(fontSize: 20, color: isDark ? Colors.indigo.shade300 : Colors.indigo, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(
              'If you have already posted a date sheet, it might be filtered out. Try refreshing or check your role settings.', 
              textAlign: TextAlign.center, 
              style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade600, fontSize: 14)
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _createNewDateSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Create Your First Date Sheet'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo, 
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text('Connection Error', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 24),
            if (error.contains('401'))
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false), 
                child: const Text('Sign In Again'),
              )
            else
              ElevatedButton(onPressed: _refresh, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }

  Widget _buildListView(List<DateSheet> dateSheets, bool isDark) {
    final published = dateSheets.where((ds) => ds.status == 'published').toList();
    final drafts = dateSheets.where((ds) => ds.status != 'published').toList();

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        if (drafts.isNotEmpty) ...[
          _buildSectionHeader("Drafts / Needs Review", Icons.edit_note, Colors.orange, isDark),
          ...drafts.map((ds) => _buildDateSheetCard(ds, isDark)),
          const SizedBox(height: 24),
        ],
        if (published.isNotEmpty) ...[
          _buildSectionHeader("Published Date Sheets", Icons.check_circle_outline, Colors.green, isDark),
          ...published.map((ds) => _buildDateSheetCard(ds, isDark)),
        ],
      ],
    );
  }

  Widget _buildDateSheetCard(DateSheet ds, bool isDark) {
    bool isPublished = ds.status == 'published';
    
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)),
      child: InkWell(
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (context) => DateSheetEditorScreen(id: ds.id)));
          _refresh();
        },
        onLongPress: () => _confirmDelete(ds),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: (isPublished ? Colors.green : Colors.orange).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(isPublished ? Icons.calendar_month : Icons.edit_calendar, color: isPublished ? Colors.green : Colors.orange),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ds.course, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 2),
                    Text('Semester ${ds.semester} • ${ds.examType}', style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('Year: ${ds.year}', style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade400, fontSize: 11)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildStatusBadge(ds.status),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onPressed: () => _confirmDelete(ds),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward_ios, size: 12, color: isDark ? Colors.white38 : Colors.grey),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    bool isPublished = status == 'published';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: (isPublished ? Colors.green : Colors.orange).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(
        isPublished ? "PUBLISHED" : "DRAFT",
        style: TextStyle(color: isPublished ? Colors.green : Colors.orange, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _createNewDateSheet(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        String? selectedClass = _classes.isNotEmpty ? _classes.first : null;
        int semester = 1;
        int year = DateTime.now().year;
        String examType = 'Final';

        return AlertDialog(
          title: const Text('Add New Date Sheet'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedClass,
                  decoration: const InputDecoration(labelText: 'Target Class'),
                  items: _classes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => selectedClass = val,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: semester,
                  decoration: const InputDecoration(labelText: 'Semester'),
                  items: [1, 2, 3, 4, 5, 6, 7, 8]
                      .map((s) => DropdownMenuItem(value: s, child: Text('Semester $s')))
                      .toList(),
                  onChanged: (val) => semester = val ?? 1,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: year,
                  decoration: const InputDecoration(labelText: 'Year'),
                  items: [DateTime.now().year - 1, DateTime.now().year, DateTime.now().year + 1]
                      .map((y) => DropdownMenuItem(value: y, child: Text(y.toString())))
                      .toList(),
                  onChanged: (val) => year = val ?? DateTime.now().year,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: examType,
                  items: ['Mid-term', 'Final', 'Monthly Quiz', 'Internal']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) => examType = val ?? 'Final',
                  decoration: const InputDecoration(labelText: 'Exam Type'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                try {
                  final newDs = DateSheet(
                    id: 0,
                    classId: selectedClass ?? 'N/A',
                    course: selectedClass ?? 'N/A',
                    semester: semester,
                    year: year,
                    examType: examType,
                    published: false,
                    status: 'draft',
                    createdAt: DateTime.now(),
                  );
                  final id = await _service.createDateSheet(newDs);
                  Navigator.pop(context);
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => DateSheetEditorScreen(id: id)),
                  );
                  _refresh();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Create & Open Editor'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(DateSheet ds) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Date Sheet?'),
        content: Text('Are you sure you want to delete the ${ds.examType} date sheet for ${ds.course} (Sem ${ds.semester})? This will also delete all exam entries within it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              try {
                await _service.deleteDateSheet(ds.id);
                Navigator.pop(context);
                _refresh();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Date sheet deleted successfully')));
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
