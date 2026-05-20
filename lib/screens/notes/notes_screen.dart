import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../models/note_model.dart';
import '../../services/smart_api_service.dart';
import '../../services/live_attendance_service.dart';
import 'upload_notes_screen.dart';
import 'package:intl/intl.dart';
import '../../config/app_config.dart';

class NotesScreen extends StatefulWidget {
  final bool isTeacher; 
  final String? subjectId;
  final String? subjectName;
  final int? semester;

  const NotesScreen({
    Key? key, 
    required this.isTeacher, 
    this.subjectId,
    this.subjectName,
    this.semester,
  }) : super(key: key);

  @override
  _NotesScreenState createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final SmartApiService _apiService = SmartApiService();
  final LiveAttendanceService _liveService = LiveAttendanceService();
  
  List<NoteModel> _pinnedNotes = [];
  List<NoteModel> _regularNotes = [];
  List<NoteModel> _allNotes = [];
  bool _isLoading = true;
  String? _currUserId;
  String? _currRole;
  final TextEditingController _searchController = TextEditingController();

  // Teacher Filter State
  List<dynamic> _assignments = [];
  String? _selectedClass;
  int? _selectedSubjectId;
  int? _selectedSemester;
  List<String> _systemClasses = [];
  List<dynamic> _systemSubjects = [];
  bool _isContextLoading = false;
  
  // Card Expansion State
  final Set<int> _expandedNotes = {};

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  Future<void> _initializeScreen() async {
    final prefs = await SharedPreferences.getInstance();
    _currUserId = prefs.getString("studentId");
    _currRole = prefs.getString("userRole");

    if (widget.isTeacher) {
      // Load persistence
      _selectedClass = prefs.getString("notes_last_class");
      _selectedSubjectId = prefs.getInt("notes_last_subject");
      _selectedSemester = widget.semester ?? prefs.getInt("notes_last_semester");
      
      await _loadTeacherAssignments();
    } else if (_currRole == 'student') {
      _selectedSemester = widget.semester ?? prefs.getInt("userSemester");
    }
    
    _fetchNotes();
  }

  Future<void> _loadTeacherAssignments() async {
    if (_currUserId == null) return;
    setState(() => _isContextLoading = true);
    
    final result = await _liveService.getTeacherContext(int.parse(_currUserId!));
    if (result['success'] == true) {
      setState(() {
        _assignments = result['data'] ?? [];
        
        // Handle metadata from various possible keys for robustness
        final classes = result['all_classes'] ?? (result['data'] is Map ? result['data']['all_classes'] : null);
        _systemClasses = List<String>.from(classes ?? []);
        
        final subjects = result['all_subjects'] ?? (result['data'] is Map ? result['data']['all_subjects'] : null);
        _systemSubjects = List<dynamic>.from(subjects ?? []);
        
        _isContextLoading = false;
      });
    } else {
      setState(() => _isContextLoading = false);
    }
  }

  Future<void> _savePersistence() async {
    final prefs = await SharedPreferences.getInstance();
    if (_selectedClass != null) {
      await prefs.setString("notes_last_class", _selectedClass!);
    } else {
      await prefs.remove("notes_last_class");
    }
    
    if (_selectedSubjectId != null) {
      await prefs.setInt("notes_last_subject", _selectedSubjectId!);
    } else {
      await prefs.remove("notes_last_subject");
    }

    if (_selectedSemester != null) {
      await prefs.setInt("notes_last_semester", _selectedSemester!);
    } else {
      await prefs.remove("notes_last_semester");
    }
  }

  Future<void> _fetchNotes() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userClass = prefs.getString("userClass");
      
      // For teachers, we use the selected filters. 
      // For students, we use the passed subjectId or filtered by their class.
      final notes = await _apiService.fetchNotes(
        classId: widget.isTeacher ? _selectedClass : ((_currRole == 'student') ? userClass : null),
        semester: _selectedSemester,
        subjectId: widget.isTeacher 
            ? (_selectedSubjectId?.toString()) 
            : (widget.subjectId == 'all' ? null : widget.subjectId),
      );
      
      setState(() {
        _allNotes = notes;
        _organizeNotes(notes);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _organizeNotes(List<NoteModel> notes) {
    _pinnedNotes = notes.where((n) => n.isPinned).toList();
    _regularNotes = notes.where((n) => !n.isPinned).toList();
  }

  Future<void> _togglePin(NoteModel note) async {
    final success = await _apiService.toggleNotePin(note.id);
    if (success) {
      _fetchNotes();
    }
  }

  void _filterNotes(String query) {
    final searchLower = query.toLowerCase();
    setState(() {
      final filtered = _allNotes.where((note) {
        return note.title.toLowerCase().contains(searchLower) || 
               note.subjectName.toLowerCase().contains(searchLower) ||
               note.content.toLowerCase().contains(searchLower);
      }).toList();
      _organizeNotes(filtered);
    });
  }

  Future<void> _deleteNote(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Note"),
        content: const Text("Are you sure you want to remove this academic note?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Delete", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      final success = await _apiService.deleteNote(id);
      if (success) {
        _fetchNotes();
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _replaceFile(int id) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() => _isLoading = true);
      final response = await _apiService.replaceNote(
        noteId: id,
        file: File(result.files.single.path!),
      );
      
      if (response == 'success') {
        _fetchNotes();
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _openFile(String filePath) async {
    final urlStr = AppConfig.getFileUrl(filePath);
    if (urlStr.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No file associated with this record')),
        );
        return;
    }
    
    final url = Uri.parse(urlStr);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open file'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(widget.subjectName ?? 'Academic Notes'),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontSize: 18, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: isDark ? Colors.white : const Color(0xFF1E293B)),
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          _buildSearchBar(),
          
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchNotes,
              child: _isLoading && _allNotes.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _allNotes.isEmpty
                      ? _buildEmptyState()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                          children: [
                            if (_pinnedNotes.isNotEmpty && !widget.isTeacher) ...[
                              _buildSectionHeader("Pinned", Icons.push_pin_rounded),
                              ..._pinnedNotes.map((n) => _buildNoteCard(n)),
                              const SizedBox(height: 16),
                            ],
                            _buildSectionHeader(widget.isTeacher ? "Upload History" : "Recent Notes", 
                              widget.isTeacher ? Icons.history_rounded : Icons.notes_rounded),
                            ..._regularNotes.map((n) => _buildNoteCard(n)),
                            // Also show pinned in history for teachers or if wanted
                            if (widget.isTeacher) ..._pinnedNotes.map((n) => _buildNoteCard(n)),
                          ],
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: (widget.isTeacher || _currRole == 'student')
          ? _buildFAB()
          : null,
    );
  }

  Widget _buildFilterBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_isContextLoading) return const LinearProgressIndicator(minHeight: 2);
    
    return Column(
      children: [
        if (widget.isTeacher)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            child: Row(
              children: [
                // Class Dropdown
                Expanded(
                  child: _buildFilterDropdown<String?>(
                    value: _selectedClass,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null, 
                        child: Text("All Classes", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold))
                      ),
                      ..._systemClasses.map((c) => DropdownMenuItem<String?>(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))),
                    ],
                    hint: "Class",
                    onChanged: (val) {
                      setState(() => _selectedClass = val);
                      _savePersistence();
                      _fetchNotes();
                    }
                  ),
                ),
                const SizedBox(width: 8),
                // Subject Dropdown
                Expanded(
                  child: _buildFilterDropdown<int?>(
                    value: _selectedSubjectId,
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null, 
                        child: Text("All Subjects", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold))
                      ),
                      ..._systemSubjects.map((s) => DropdownMenuItem<int?>(value: s['id'], child: Text(s['name'], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))),
                    ],
                    hint: "Subject",
                    onChanged: (val) {
                      setState(() => _selectedSubjectId = val);
                      _savePersistence();
                      _fetchNotes();
                    }
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          child: _buildFilterDropdown<int?>(
            value: _selectedSemester,
            items: List.generate(8, (i) => i + 1).map((s) => DropdownMenuItem<int?>(
              value: s, 
              child: Text("Semester $s", style: const TextStyle(fontSize: 13))
            )).toList(),
            hint: "Semester",
            onChanged: (val) {
              setState(() => _selectedSemester = val);
              _savePersistence();
              _fetchNotes();
            }
          ),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown<T>({T? value, required List<DropdownMenuItem<T>> items, required String hint, required Function(T?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          hint: Text(hint, style: const TextStyle(fontSize: 13)),
          isExpanded: true,
          onChanged: (val) => onChanged(val),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      child: TextField(
        controller: _searchController,
        onChanged: _filterNotes,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search title or content...',
          prefixIcon: const Icon(Icons.search, size: 20, color: Colors.indigo),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: isDark ? Colors.white70 : const Color(0xFF64748B)),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12, 
              fontWeight: FontWeight.bold, 
              color: isDark ? Colors.white70 : const Color(0xFF64748B),
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(NoteModel note) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String dateStr = _formatNoteDate(note.createdAt);
    final bool isExpanded = _expandedNotes.contains(note.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: note.isPinned ? Border.all(color: Colors.amber.withOpacity(0.3), width: 1) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openFile(note.filePath),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Header Info (Type/Date)
                Row(
                  children: [
                    _buildTypeTag(note),
                    const Spacer(),
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 11, 
                        fontWeight: FontWeight.w600,
                        color: dateStr.contains("Today") || dateStr.contains("Yesterday") 
                            ? Colors.indigo 
                            : Colors.grey[500]
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Primary: Description (Title or Content depending on use)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isExpanded) _expandedNotes.remove(note.id);
                      else _expandedNotes.add(note.id);
                    });
                  },
                  child: Text(
                    note.content.isNotEmpty ? note.content : note.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1E293B),
                      height: 1.4,
                    ),
                    maxLines: isExpanded ? null : 2,
                    overflow: isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  ),
                ),
                
                if (note.content.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    note.title,
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.grey[600]),
                  ),
                ],
                
                const SizedBox(height: 16),
                
                // Bottom Row: Meta Tags & Actions
                Row(
                  children: [
                    _buildTag(note.subjectName, Colors.indigo),
                    const SizedBox(width: 8),
                    if (widget.isTeacher) _buildTag(note.classId ?? "All", Colors.blueGrey),
                    const Spacer(),
                    // Actions (Delete/Replace/Star)
                    if (widget.isTeacher) ...[
                      _buildIconButton(Icons.edit_document, Colors.blue, () => _replaceFile(note.id)),
                      _buildIconButton(Icons.delete_outline, Colors.red, () => _deleteNote(note.id)),
                    ],
                    _buildIconButton(
                      note.isPinned ? Icons.star_rounded : Icons.star_border_rounded,
                      note.isPinned ? Colors.amber : Colors.grey[400]!,
                      () => _togglePin(note)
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

  String _formatNoteDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date).inDays;
      
      if (DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(now)) {
        return "Today, ${DateFormat('jm').format(date)}";
      } else if (diff == 1 || (diff == 0 && date.day != now.day)) {
        return "Yesterday, ${DateFormat('jm').format(date)}";
      } else {
        return DateFormat('MMM dd, yyyy').format(date);
      }
    } catch (e) {
      return dateStr.split(' ')[0];
    }
  }

  Widget _buildTypeTag(NoteModel note) {
    final bool isPdf = note.filePath.toLowerCase().endsWith('.pdf');
    final String label = note.isTask ? "TASK" : (isPdf ? "PDF" : "NOTE");
    final Color color = note.isTask ? Colors.deepOrange : (isPdf ? Colors.red : Colors.blue);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(note.isTask ? Icons.info_outline : Icons.description_outlined, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, Color color, VoidCallback onTap) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18, color: color),
        onPressed: onTap,
      ),
    );
  }

  Widget _buildFileIcon(NoteModel note) {
    final bool isPdf = note.filePath.toLowerCase().endsWith('.pdf');
    final Color color = note.isTask ? Colors.deepOrange : (isPdf ? Colors.red : Colors.blue);
    
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        note.isTask ? Icons.info_outline : (isPdf ? Icons.picture_as_pdf_outlined : Icons.description_outlined),
        color: color,
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildEmptyState() {
    final bool isAllClasses = _selectedClass == null;
    final bool hasFilter = widget.isTeacher && !isAllClasses;
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_stories_outlined, size: 64, color: Colors.indigo.shade200),
            ),
            const SizedBox(height: 24),
            Text(
              (widget.isTeacher || isAllClasses) ? "Start your knowledge base" : "No Notes Found",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isTeacher
                ? (isAllClasses 
                    ? "You haven't uploaded any notes yet. Upload your first material to help your students."
                    : "No records found for $_selectedClass. Upload material for this class.")
                : "Try adjusting your filters or search keywords.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.5),
            ),
            if (widget.isTeacher) ...[
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () async {
                   bool? isUploaded = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const UploadNotesScreen()),
                  );
                  if (isUploaded == true) _fetchNotes();
                },
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text("Upload First Note", style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      backgroundColor: Colors.indigo,
      icon: const Icon(Icons.cloud_upload_outlined, color: Colors.white),
      label: const Text("Upload", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      onPressed: () async {
         bool? isUploaded = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const UploadNotesScreen()),
        );
        if (isUploaded == true) {
          _fetchNotes();
        }
      },
    );
  }
}
