import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/smart_api_service.dart';
import 'notes_screen.dart';

class StudentSubjectSelectionScreen extends StatefulWidget {
  const StudentSubjectSelectionScreen({Key? key}) : super(key: key);

  @override
  _StudentSubjectSelectionScreenState createState() => _StudentSubjectSelectionScreenState();
}

class _StudentSubjectSelectionScreenState extends State<StudentSubjectSelectionScreen> {
  final SmartApiService _apiService = SmartApiService();
  List<dynamic> _subjects = [];
  bool _isLoading = true;
  int? _selectedSemester;
  int? _userSemester;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _userSemester = prefs.getInt("userSemester");
    _selectedSemester = _userSemester;
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final classId = prefs.getString("userClass") ?? "";
      
      final subjects = await _apiService.fetchStudentSubjects(classId, semester: _selectedSemester);
      setState(() {
        _subjects = subjects;
        _subjects.insert(0, {'id': 'all', 'name': 'All Subjects', 'code': 'ALL'});
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Color _getSubjectColor(String name) {
    name = name.toLowerCase();
    if (name.contains('web')) return const Color(0xFF3B82F6); // Blue
    if (name.contains('data') || name.contains('math')) return const Color(0xFF6366F1); // Indigo
    if (name.contains('network') || name.contains('system')) return const Color(0xFFF59E0B); // Amber
    if (name.contains('lab')) return const Color(0xFF10B981); // Emerald
    if (name.contains('all')) return const Color(0xFF64748B); // Slate
    return const Color(0xFF8B5CF6); // Violet (Default)
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('My Subjects'),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 20, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: isDark ? Colors.white : const Color(0xFF1E293B)),
      ),
      body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "Choose a subject to view related notes and materials",
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedSemester,
                            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                            style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 13),
                            items: List.generate(8, (i) => i + 1).map((s) => DropdownMenuItem(
                              value: s,
                              child: Text("Semester $s"),
                            )).toList(),
                            onChanged: (val) {
                              setState(() => _selectedSemester = val);
                              _loadSubjects();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLoading)
                  const Expanded(child: Center(child: CircularProgressIndicator()))
                else if (_subjects.length <= 1) // Only 'All Subjects' is there
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.auto_stories_outlined, size: 80, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text(
                            "No subjects found for this semester",
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 16, fontWeight: FontWeight.w500),
                          ),
                          const Text(
                            "Check other semesters or contact your teacher",
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(20),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.1,
                      ),
                      itemCount: _subjects.length,
                      itemBuilder: (context, index) {
                        final sub = _subjects[index];
                        final color = _getSubjectColor(sub['name']);
                        
                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => NotesScreen(
                                  isTeacher: false,
                                  subjectId: sub['id'].toString(),
                                  subjectName: sub['name'],
                                  semester: _selectedSemester,
                                ),
                              ),
                            );
                          },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(isDark ? 0.2 : 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                            border: Border.all(color: color.withOpacity(isDark ? 0.3 : 0.12), width: 1.5),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.menu_book_rounded,
                                  color: color,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  sub['name'],
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sub['code'] ?? "",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: color.withOpacity(0.8),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
