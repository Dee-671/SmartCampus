import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/performance_service.dart';
import '../../services/smart_api_service.dart';

class StudentPerformanceScreen extends StatefulWidget {
  const StudentPerformanceScreen({super.key});

  @override
  State<StudentPerformanceScreen> createState() => _StudentPerformanceScreenState();
}

class _StudentPerformanceScreenState extends State<StudentPerformanceScreen> {
  final PerformanceService _performanceService = PerformanceService();
  final SmartApiService _apiService = SmartApiService();
  Map<String, dynamic>? performanceData;
  bool isLoading = true;
  String? errorMessage;
  int _selectedSemester = 1;
  String? _selectedClass;
  List<dynamic> _subjects = [];
  String? _selectedSubjectId = 'all';

  @override
  void initState() {
    super.initState();
    _loadInitialConfig();
  }

  Future<void> _loadInitialConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final semester = prefs.getInt("userSemester") ?? 1;
      final savedClass = prefs.getString("userClass") ?? 'MCA(FYIP)';
      setState(() {
        _selectedSemester = semester;
        _selectedClass = savedClass;
      });
      await _loadSubjects();
      await _loadData();
    } catch (e) {
      debugPrint("Error loading initial configuration: $e");
      if (mounted) {
        setState(() {
          errorMessage = e.toString();
          isLoading = false;
        });
      }
    }
  }

  Future<void> _loadSubjects() async {
    if (_selectedClass == null) return;
    try {
      final list = await _apiService.fetchStudentSubjects(_selectedClass!, semester: _selectedSemester);
      if (mounted) {
        setState(() {
          _subjects = list;
          if (_selectedSubjectId != null && _selectedSubjectId != 'all') {
            final exists = list.any((s) => s['id'].toString() == _selectedSubjectId);
            if (!exists) {
              _selectedSubjectId = 'all';
            }
          } else {
            _selectedSubjectId = 'all';
          }
        });
      }
    } catch (e) {
      debugPrint("Error loading subjects: $e");
    }
  }

  Future<void> _loadData() async {
    try {
      final res = await _performanceService.getStudentPerformance(
        semester: _selectedSemester,
        classId: _selectedClass,
        subjectId: _selectedSubjectId == 'all' ? null : _selectedSubjectId,
      );
      if (mounted) {
        setState(() {
          performanceData = res['data'];
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.toString();
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Performance Analytics", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).cardColor,
        foregroundColor: Theme.of(context).textTheme.titleLarge?.color,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildSemesterSelector(),
                        const SizedBox(height: 12),
                        _buildSubjectSelector(),
                        const SizedBox(height: 20),
                        _buildOverallCard(),
                        const SizedBox(height: 24),
                        const Text("Performance Trends",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        _buildTrendChart(),
                        const SizedBox(height: 24),
                        _buildAreasSummary(),
                        const SizedBox(height: 24),
                        const Text("Breakdown",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        _buildBreakdownGrid(),
                        const SizedBox(height: 24),
                        const Text("Suggestions for You",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        _buildSuggestionsList(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _loadData, child: const Text("Retry")),
        ],
      ),
    );
  }

  Widget _buildSemesterSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_view_day, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text("Semester:", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
          const Spacer(),
          DropdownButton<int>(
            value: _selectedSemester,
            underline: const SizedBox(),
            items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(
              value: s,
              child: Text("Semester $s", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            )).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedSemester = val;
                  isLoading = true;
                });
                _loadSubjects().then((_) => _loadData());
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.book, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text("Subject:", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
          const SizedBox(width: 16),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: DropdownButton<String>(
                value: _selectedSubjectId ?? 'all',
                underline: const SizedBox(),
                isExpanded: true,
                alignment: Alignment.centerRight,
                items: [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text("All Subjects", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  ),
                  ..._subjects.map((sub) => DropdownMenuItem<String>(
                    value: sub['id'].toString(),
                    child: Text(
                      sub['name'].toString(), 
                      overflow: TextOverflow.ellipsis, 
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    ),
                  )),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedSubjectId = val;
                      isLoading = true;
                      _loadData();
                    });
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallCard() {
    final score = (performanceData?['overall_score'] ?? 0.0).toDouble();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "Overall Performance".toUpperCase(),
            style: GoogleFonts.inter(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 14,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${score.toInt()}",
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "%",
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              _getGradeText(score),
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getGradeText(double score) {
    if (score >= 90) return "Excellent!";
    if (score >= 75) return "Very Good";
    if (score >= 60) return "Good Progress";
    if (score >= 40) return "Needs Improvement";
    return "Focus Required";
  }

  Widget _buildTrendChart() {
    final trends = performanceData?['trends'] as List? ?? [];
    if (trends.isEmpty) return const SizedBox(height: 200, child: Center(child: Text("No trend data available")));

    return Container(
      height: 220,
      padding: const EdgeInsets.only(right: 24, top: 20, bottom: 10, left: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.05)),
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Theme.of(context).dividerColor.withOpacity(0.05),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  int idx = value.toInt();
                  if (idx >= 0 && idx < trends.length) {
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(
                        trends[idx]['week'].toString().replaceAll("Week ", "W"),
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.white38 : Colors.grey.shade500,
                          fontSize: 11,
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 20,
                reservedSize: 35,
                getTitlesWidget: (value, meta) => Text(
                  "${value.toInt()}",
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: trends.asMap().entries.map((e) {
                final val = (e.value['score'] ?? 0.0).toDouble();
                return FlSpot(e.key.toDouble(), val);
              }).toList(),
              isCurved: true,
              curveSmoothness: 0.35,
              color: const Color(0xFF5A7BFF),
              barWidth: 5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 4,
                  color: Colors.white,
                  strokeWidth: 3,
                  strokeColor: const Color(0xFF5A7BFF),
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF5A7BFF).withOpacity(0.2),
                    const Color(0xFF5A7BFF).withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAreasSummary() {
    final strong = performanceData?['strong_areas'] as List? ?? [];
    final weak = performanceData?['weak_areas'] as List? ?? [];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildAreaColumn("Strong Areas", strong, Colors.green),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildAreaColumn("Weak Areas", weak, Colors.red),
        ),
      ],
    );
  }

  Widget _buildAreaColumn(String title, List items, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text("None identified", style: TextStyle(color: Colors.grey, fontSize: 12))
        else
          Wrap(
            spacing: 8,
            children: items.map((i) => Chip(
              label: Text(i.toString(), style: const TextStyle(fontSize: 10, color: Colors.white)),
              backgroundColor: color.withOpacity(0.7),
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )).toList(),
          ),
      ],
    );
  }

  Widget _buildBreakdownGrid() {
    final breakdown = performanceData?['breakdown'] as Map<String, dynamic>? ?? {};
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: [
        _buildBreakdownItem("Attendance", (breakdown['attendance']?['percentage'] ?? 0.0).toDouble(), Colors.teal, (breakdown['attendance']?['weight'] ?? 30).toInt()),
        _buildBreakdownItem("Quizzes", (breakdown['quizzes']?['percentage'] ?? 0.0).toDouble(), Colors.orange, (breakdown['quizzes']?['weight'] ?? 35).toInt()),
        _buildBreakdownItem("Assignments", (breakdown['assignments']?['percentage'] ?? 0.0).toDouble(), Colors.purple, (breakdown['assignments']?['weight'] ?? 35).toInt()),
      ],
    );
  }

  Widget _buildBreakdownItem(String title, num perc, Color color, int weight) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade100),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  value: perc / 100,
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: color.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Text("${perc.toInt()}%",
                  style: GoogleFonts.inter(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
          Text("Weight: $weight%", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade400)),
        ],
      ),
    );
  }

  Widget _buildSuggestionsList() {
    final suggestions = performanceData?['suggestions'] as List? ?? [];
    if (suggestions.isEmpty) return const Text("You are doing great! Keep it up.");

    return Column(
      children: suggestions.map((s) => _buildSuggestionCard(s.toString())).toList(),
    );
  }

  Widget _buildSuggestionCard(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade100),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, color: Colors.orangeAccent),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color))),
        ],
      ),
    );
  }
}
