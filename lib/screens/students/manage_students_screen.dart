import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/student_model.dart';
import '../../services/smart_api_service.dart';
import '../../services/live_attendance_service.dart';
import '../../services/sync_service.dart';
import 'dart:async';

class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  _ManageStudentsScreenState createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final SmartApiService _apiService = SmartApiService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  List<Student> _allStudents = [];
  List<Student> _filteredStudents = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _assignments = [];
  String? _selectedClass;
  int _selectedSemester = 6;
  int? _selectedSubjectId;
  StreamSubscription? _syncSubscription;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _initSyncListener();
  }

  void _initSyncListener() {
    try {
      _syncSubscription = SyncService.getSyncStream().listen((snapshot) {
        if (snapshot.exists && !_isLoading) {
          debugPrint("🔄 ManageStudentsScreen: Real-time sync event received. Refreshing list...");
          _fetchStudents();
        }
      }, onError: (e) {
        debugPrint("⚠️ ManageStudentsScreen Sync Error: $e");
      });
    } catch (e) {
      debugPrint("⚠️ ManageStudentsScreen: Failed to initialize sync listener: $e");
    }
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      // Use parallel waiting with timeouts for context
      await Future.wait([
        _loadTeacherContext().timeout(const Duration(seconds: 8)),
        _fetchStudents().timeout(const Duration(seconds: 12)),
      ]);
    } catch (e) {
      debugPrint("⚠️ ManageStudentsScreen Initial Load Error: $e");
      // If students fetch fails, it already sets isLoading=false, but we do it here too for safety
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTeacherContext() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = int.tryParse(prefs.getString("studentId") ?? "0") ?? 0;
      
      final result = await _liveService.getTeacherContext(userId).timeout(const Duration(seconds: 5));
      if (result['success'] == true && mounted) {
        setState(() {
          _assignments = result['data'] is List ? result['data'] : [];
        });
      }
    } catch (e) {
      debugPrint("⚠️ ManageStudentsScreen Context Error: $e");
    }
  }

  Future<void> _fetchStudents() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.getTeacherStudents(
        classId: _selectedClass,
        semester: _selectedSemester,
        subjectId: _selectedSubjectId?.toString(),
      );
      if (mounted) {
        setState(() {
          _allStudents = data.map((s) => Student.fromJson(s)).toList();
          _filteredStudents = _allStudents;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error fetching students: $e")),
        );
      }
    }
  }

  void _filterStudents(String query) {
    setState(() {
      _filteredStudents = _allStudents
          .where((s) =>
              s.name.toLowerCase().contains(query.toLowerCase()) ||
              s.rollNumber.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _handleDelete(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Student"),
        content: Text("Are you sure you want to permanently remove ${student.name} from the system?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      setState(() => _isLoading = true);
      try {
        final success = await _apiService.deleteStudent(student.rollNumber);
        if (success) {
          await SyncService.triggerGlobalSync(); // Real-time notification
          _fetchStudents();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Student deleted")));
          }
        } else {
          throw "Server failed to delete";
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
        setState(() => _isLoading = false);
      }
    }
  }

  void _showEditDialog(Student student) {
    final nameController = TextEditingController(text: student.name);
    final deptController = TextEditingController(text: student.department);
    final classController = TextEditingController(text: student.classId == 'N/A' ? (_selectedClass ?? '') : student.classId);
    final rollController = TextEditingController(text: student.rollNumber);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(student.rollNumber.isEmpty || student.rollNumber == 'NEW' ? "Link New Student" : "Edit Student Details"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "Full Name")),
              TextField(controller: deptController, decoration: const InputDecoration(labelText: "Department/Course")),
              TextField(controller: classController, decoration: const InputDecoration(labelText: "Class ID")),
              TextField(
                controller: rollController, 
                decoration: const InputDecoration(labelText: "Roll Number"),
                enabled: student.rollNumber.isEmpty || student.rollNumber == 'NEW',
              ),
              const SizedBox(height: 10),
              if (!(student.rollNumber.isEmpty || student.rollNumber == 'NEW'))
                const Text("Note: Roll Number cannot be changed for existing profiles.", style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final roll = rollController.text.trim();
              final classId = classController.text.trim();

              if (name.isEmpty || roll.isEmpty || classId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Name, Roll Number, and Class ID are required"), backgroundColor: Colors.orange),
                );
                return;
              }

              Navigator.pop(context);
              setState(() => _isLoading = true);
              try {
                final success = await _apiService.updateStudent({
                  'user_id': student.userId,
                  'roll_number': roll,
                  'name': name,
                  'department': deptController.text.trim(),
                  'class_id': classId,
                });
                if (success) {
                  await SyncService.triggerGlobalSync(); // Trigger real-time refresh
                  _fetchStudents();
                } else {
                  setState(() => _isLoading = false);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                }
                setState(() => _isLoading = false);
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _showAddSearchDialog() {
    final searchCtrl = TextEditingController();
    List<Student> searchResults = [];
    bool isSearching = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text("Add Student to Class", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: searchCtrl,
                decoration: InputDecoration(
                  hintText: "Search by Roll No or Name...",
                  prefixIcon: const Icon(Icons.person_search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onChanged: (val) async {
                  if (val.length < 2) {
                    setModalState(() {
                      searchResults = [];
                      isSearching = false;
                    });
                    return;
                  }
                  setModalState(() => isSearching = true);
                  try {
                    final data = await _apiService.searchStudents(val).timeout(const Duration(seconds: 10));
                    setModalState(() {
                      searchResults = data.map((s) => Student.fromJson(s)).toList();
                      isSearching = false;
                    });
                  } catch (e) {
                    setModalState(() => isSearching = false);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Search failed: $e"), backgroundColor: Colors.redAccent),
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 20),
              Expanded(
                child: isSearching
                    ? const Center(child: CircularProgressIndicator())
                    : searchResults.isEmpty && searchCtrl.text.length >= 2
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
                                const SizedBox(height: 8),
                                const Text("No matching students found", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: searchResults.length,
                            itemBuilder: (context, index) {
                              final s = searchResults[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.indigo.shade50,
                                  child: const Icon(Icons.person, color: Color(0xFF1A237E)),
                                ),
                                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(s.rollNumber == 'NEW' || s.rollNumber.isEmpty ? "New Student (No ID)" : "ID: ${s.rollNumber} | ${s.classId}"),
                                trailing: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _showEditDialog(s);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1A237E),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                  child: const Text("LINK"),
                                ),
                              );
                            },
                          ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text("⚠️ If not found, please contact Admin for creation.", style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Manage Students", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1A237E),
        elevation: 0,
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStickyHeader(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchStudents,
                    child: _filteredStudents.isEmpty ? _buildEmptyState() : _buildList(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStickyHeader() {
    // 1. Generate Unique Classes (Filtered by Semester)
    final List<String> uniqueClasses = _assignments
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester)
        .map((a) => a['class_id'].toString())
        .toSet()
        .toList();
    
    // 2. Filter Assignments for Subject List based on current Class & Semester selection
    final List<dynamic> classFilteredAssignments = _assignments.where((a) => 
        int.tryParse(a['semester'].toString()) == _selectedSemester &&
        (_selectedClass == null || a['class_id'].toString() == _selectedClass)
    ).toList();
    
    // 3. Generate Unique Subjects for the dropdown (from filtered assignments)
    final Map<int, String> uniqueSubjects = {};
    for (var a in classFilteredAssignments) {
        if (a != null && a['subject_id'] != null) {
          uniqueSubjects[int.tryParse(a['subject_id'].toString()) ?? 0] = a['name']?.toString() ?? 'Unnamed Subject';
        }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      color: const Color(0xFF1A237E),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildFilterDropdown<int>(
                  hint: "Semester",
                  value: _selectedSemester,
                  items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => 
                    DropdownMenuItem(value: s, child: Text("Sem $s", style: const TextStyle(fontSize: 13)))
                  ).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedSemester = val!;
                      _selectedClass = null;
                      _selectedSubjectId = null;
                    });
                    _fetchStudents();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _buildFilterDropdown<String>(
                  hint: "All Classes",
                  value: _selectedClass,
                  items: uniqueClasses.map((c) => 
                    DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))
                  ).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedClass = val;
                      _selectedSubjectId = null;
                    });
                    _fetchStudents();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: _buildFilterDropdown<int>(
                  hint: "All Subjects",
                  value: _selectedSubjectId,
                  items: uniqueSubjects.entries.map((e) => 
                    DropdownMenuItem<int>(
                      value: e.key, 
                      child: Text(e.value, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)
                    )
                  ).toList(),
                  onChanged: (val) {
                    setState(() => _selectedSubjectId = val);
                    _fetchStudents();
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.filter_alt_off, color: Colors.white70),
                onPressed: () {
                  setState(() {
                    _selectedSemester = 6;
                    _selectedClass = null;
                    _selectedSubjectId = null;
                  });
                  _fetchStudents();
                },
              )
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: _filterStudents,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Search in selection...",
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: Colors.white70, size: 20),
              filled: true,
              fillColor: Colors.white10,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          dropdownColor: const Color(0xFF1A237E),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredStudents.length,
      itemBuilder: (context, index) {
        final s = _filteredStudents[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.indigo.shade50,
                  child: Text(s.name[0], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color)),
                      const SizedBox(height: 4),
                      Text("Roll: ${s.rollNumber}", style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 13)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          _badge(s.classId, Colors.blue),
                          if (s.subjectName != null && s.subjectName!.isNotEmpty) ...[
                             const SizedBox(width: 6),
                             _badge(s.subjectName!, Colors.green),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(icon: const Icon(Icons.edit_outlined, color: Colors.blue), onPressed: () => _showEditDialog(s)),
                    IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _handleDelete(s)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text("No students assigned to your classes", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("Please contact the administrator to assign students", style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
        ],
      ),
    );
  }
}
