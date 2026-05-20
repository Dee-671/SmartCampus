import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import '../../models/question_paper_model.dart';
import '../../services/question_paper_service.dart';
import 'upload_paper_screen.dart';
import 'paper_details_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuestionPaperListScreen extends StatefulWidget {
  final int? subjectId;
  const QuestionPaperListScreen({super.key, this.subjectId});

  @override
  _QuestionPaperListScreenState createState() => _QuestionPaperListScreenState();
}

class _QuestionPaperListScreenState extends State<QuestionPaperListScreen> {
  final QuestionPaperService _paperService = QuestionPaperService();
  List<QuestionPaper> _papers = [];
  List<QuestionPaper> _trendingPapers = [];
  bool _isLoading = true;
  String _userRole = 'student';
  int? _currentTeacherId;
  String _searchQuery = '';
  
  // Filter variables
  int? _selectedSemester;
  int? _selectedYear;
  String? _selectedExamType;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userRole = prefs.getString('userRole') ?? 'student';
        _currentTeacherId = int.tryParse(prefs.getString('teacherId') ?? '');
      });
    }
    await _fetchPapers();
    await _fetchTrending();
  }

  int _totalInDb = 0;

  Future<void> _fetchPapers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      String endpoint = 'papers/list?';
      if (widget.subjectId != null) endpoint += 'subject_id=${widget.subjectId}&';
      if (_selectedSemester != null) endpoint += 'semester=$_selectedSemester&';
      if (_selectedYear != null) endpoint += 'year=$_selectedYear&';
      if (_selectedExamType != null) endpoint += 'exam_type=$_selectedExamType&';
      if (_searchQuery.isNotEmpty) endpoint += 'query=$_searchQuery&';

      final response = await _paperService.getPapersRaw(endpoint);
      
      if (mounted) {
        setState(() {
          if (response != null && response.statusCode == 200) {
            final data = json.decode(response.body);
            if (data['data'] != null) {
              _papers = (data['data'] as List).map((j) => QuestionPaper.fromJson(j)).toList();
            }
            _totalInDb = data['diagnostic']?['total_in_db'] ?? 0;
          } else {
            // Handle error status code or null response
            print("Failed to fetch papers: ${response?.statusCode}");
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching papers: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading papers: $e"))
        );
      }
    }
  }

  Future<void> _fetchTrending() async {
    try {
      final trending = await _paperService.getTrending();
      if (mounted) {
        setState(() {
          _trendingPapers = trending;
        });
      }
    } catch (e) {
      print("Error fetching trending: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 24),
                  if (_trendingPapers.isNotEmpty) ...[
                    _buildSectionHeader("Trending Papers", Icons.whatshot_rounded, Colors.orange),
                    const SizedBox(height: 16),
                    _buildTrendingList(),
                    const SizedBox(height: 32),
                  ],
                  _buildSectionHeader("All Question Papers", Icons.auto_stories_rounded, Colors.indigo),
                  const SizedBox(height: 8),
                  _buildFilterChips(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          _isLoading
              ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              : _papers.isEmpty
                  ? _buildEmptyState()
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildPaperCard(_papers[index]),
                          childCount: _papers.length,
                        ),
                      ),
                    ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: _userRole == 'teacher'
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const UploadPaperScreen()),
              ).then((_) => _fetchPapers()),
              backgroundColor: Colors.indigo,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text("Upload Paper", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
            )
          : null,
    );
  }

  Widget _buildSliverAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          "Question Papers",
          style: GoogleFonts.inter(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        background: Container(color: isDark ? const Color(0xFF1E293B) : Colors.white),
      ),
      actions: [
        const SizedBox(width: 8),
      ],
    );
  }

  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Text(message),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        onChanged: (val) {
          setState(() => _searchQuery = val);
          _fetchPapers();
        },
        decoration: InputDecoration(
          hintText: "Search by subject or title...",
          hintStyle: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: Colors.indigo),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingList() {
    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _trendingPapers.length,
        itemBuilder: (context, index) {
          final paper = _trendingPapers[index];
          return Container(
            width: 240,
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.indigo.shade700, Colors.indigo.shade500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.indigo.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        paper.subjectCode ?? "N/A",
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Icon(Icons.trending_up_rounded, color: Colors.white, size: 16),
                  ],
                ),
                const Spacer(),
                Text(
                  paper.title,
                  style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${paper.accessCount} ${paper.accessCount == 1 ? 'view' : 'views'}",
                  style: GoogleFonts.inter(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterDropdown<int>(
            "Semester",
            _selectedSemester,
            [1, 2, 3, 4, 5, 6, 7, 8],
            (val) => setState(() { _selectedSemester = val; _fetchPapers(); }),
          ),
          const SizedBox(width: 8),
          _buildFilterDropdown<int>(
            "Year",
            _selectedYear,
            List.generate(6, (index) => DateTime.now().year - index), // Correctly shows current year down to past 5
            (val) => setState(() { _selectedYear = val; _fetchPapers(); }),
          ),
          const SizedBox(width: 8),
          _buildFilterDropdown<String>(
            "Type",
            _selectedExamType,
            ['Mid-term', 'Final', 'Internal', 'Practice'],
            (val) => setState(() { _selectedExamType = val; _fetchPapers(); }),
          ),
          const SizedBox(width: 8),
          if (_selectedSemester != null || _selectedYear != null || _selectedExamType != null)
            TextButton(
              onPressed: () => setState(() {
                _selectedSemester = null;
                _selectedYear = null;
                _selectedExamType = null;
                _fetchPapers();
              }),
              child: const Text("Clear Filters", style: TextStyle(color: Colors.redAccent)),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown<T>(String label, T? value, List<T> items, Function(T?) onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: value != null ? Colors.indigo.withOpacity(0.1) : (isDark ? const Color(0xFF1E293B) : Colors.white),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: value != null ? Colors.indigo : (isDark ? Colors.white10 : Colors.grey.shade300)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          hint: Text(label, style: TextStyle(fontSize: 12, color: value != null ? Colors.indigo : Colors.grey)),
          value: value,
          onChanged: onChanged,
          items: items.map((T item) {
            return DropdownMenuItem<T>(
              value: item,
              child: Text(item.toString(), style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPaperCard(QuestionPaper paper) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.1 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => PaperDetailsScreen(paper: paper)),
        ).then((_) => _fetchTrending()),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: _getSourceColor(paper.sourceType).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_getSourceIcon(paper.sourceType), color: _getSourceColor(paper.sourceType)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          paper.title,
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${paper.subjectName ?? 'Unknown Subject'} • ${paper.year}",
                          style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  if (paper.isVerified)
                    const Icon(Icons.verified_rounded, color: Colors.green, size: 20),
                  if (_userRole == 'teacher')
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      onPressed: () => _confirmDelete(paper),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSourceTag(paper.sourceType),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text("${paper.durationMinutes}m", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(width: 12),
                      const Icon(Icons.assignment_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text("${paper.totalMarks} Marks", style: const TextStyle(fontSize: 12, color: Colors.grey)),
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

  Widget _buildSourceTag(String source) {
    Color color = _getSourceColor(source);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        source == "Teacher" ? "📂 Uploaded" : (source == "External" ? "🌐 Imported" : "🤖 AI Generated"),
        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Color _getSourceColor(String source) {
    switch (source) {
      case 'Teacher': return Colors.indigo;
      case 'External': return Colors.blue;
      case 'AI': return Colors.purple;
      default: return Colors.grey;
    }
  }

  IconData _getSourceIcon(String source) {
    switch (source) {
      case 'Teacher': return Icons.folder_shared_rounded;
      case 'External': return Icons.public_rounded;
      case 'AI': return Icons.auto_awesome_rounded;
      default: return Icons.description_rounded;
    }
  }

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 60, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(
            "No question papers found",
            style: GoogleFonts.inter(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "Try adjusting your filters or search query.",
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => setState(() {
              _selectedSemester = null;
              _selectedYear = null;
              _selectedExamType = null;
              _fetchPapers();
            }),
            child: const Text("Clear All Filters"),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(QuestionPaper paper) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Paper?"),
        content: Text("Are you sure you want to delete '${paper.title}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final res = await _paperService.deletePaper(paper.id);
              if (res['success']) {
                _fetchPapers();
                _fetchTrending();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Paper deleted")));
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
