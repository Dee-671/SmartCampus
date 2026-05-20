import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/performance_service.dart';

class TeacherPerformanceScreen extends StatefulWidget {
  const TeacherPerformanceScreen({super.key});

  @override
  State<TeacherPerformanceScreen> createState() => _TeacherPerformanceScreenState();
}

class _TeacherPerformanceScreenState extends State<TeacherPerformanceScreen> {
  final PerformanceService _performanceService = PerformanceService();
  List<dynamic> _assignments = [];
  String? selectedClass;
  String? selectedSubject;
  int _selectedSemester = 6;
  bool isLoading = true;
  String? errorMessage;
  List<dynamic> classPerformance = [];
  List<dynamic> classTrends = [];

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  Future<void> _loadContext() async {
    setState(() => isLoading = true);
    try {
      final res = await _performanceService.getContext();
      if (mounted) {
        setState(() {
          _assignments = res['data'] is List ? res['data'] : [];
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

  Future<void> _loadData() async {
    if (selectedClass == null) {
      setState(() {
        isLoading = false;
        classPerformance = [];
        classTrends = [];
      });
      return;
    }
    
    setState(() => isLoading = true);
    try {
      final res = await _performanceService.getClassPerformance(
        classId: selectedClass,
        subjectId: selectedSubject,
        semester: _selectedSemester,
      );
      if (mounted) {
        setState(() {
          classPerformance = res['data'] is List ? res['data'] : [];
          classTrends = res['trends'] is List ? res['trends'] : [];
          isLoading = false;
          errorMessage = null;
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text("Class Performance", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? _buildErrorState()
              : Column(
                  children: [
                    _buildFilters(isDark),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildClassSummary(isDark),
                            const SizedBox(height: 24),
                            Text("Class Performance Trends",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(height: 16),
                            _buildTrendChart(isDark),
                            const SizedBox(height: 24),
                            Text("Performance Distribution",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(height: 16),
                            _buildDistributionChart(isDark),
                            const SizedBox(height: 24),
                            Text("Student Rankings",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                            const SizedBox(height: 16),
                            _buildStudentList(isDark),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildFilters(bool isDark) {
    // 1. Unique Classes for the selected semester
    final uniqueClasses = _assignments
        .where((a) => int.tryParse(a['semester'].toString()) == _selectedSemester)
        .map((a) => a['class_id'].toString().trim())
        .toSet()
        .toList();
    uniqueClasses.sort();

    // 2. Unique Subjects for the selected semester & class
    final allAssignments = _assignments.where((a) => 
        int.tryParse(a['semester'].toString()) == _selectedSemester &&
        (selectedClass == null || a['class_id'].toString().trim() == selectedClass?.trim())
    ).toList();

    // Deduplicate subjects by subject_id
    final Map<String, dynamic> uniqueSubjectsMap = {};
    for (var a in allAssignments) {
      final id = a['subject_id'].toString();
      if (!uniqueSubjectsMap.containsKey(id)) {
        uniqueSubjectsMap[id] = a;
      }
    }
    final filteredAssignments = uniqueSubjectsMap.values.toList();

    return Container(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              // Semester Selector
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedSemester,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(value: s, child: Text("Sem $s", style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedSemester = val!;
                          selectedClass = null;
                          selectedSubject = null;
                        });
                        _loadData();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Class Selector
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedClass,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      hint: Text("Class", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
                      items: uniqueClasses.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedClass = val;
                          selectedSubject = null;
                        });
                        _loadData();
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Subject Selector
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedSubject,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      hint: Text("Subject", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
                      items: filteredAssignments.map((a) {
                        final String id = a['subject_id'].toString();
                        return DropdownMenuItem<String>(
                          value: id, 
                          child: Text(a['subject_name'] ?? a['name'] ?? "Subject", style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() => selectedSubject = val);
                        _loadData();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClassSummary(bool isDark) {
    double avgScore = classPerformance.isNotEmpty
        ? classPerformance.map((e) => (e['score'] ?? 0) as num).reduce((a, b) => a + b) / classPerformance.length
        : 0;
    return Row(
      children: [
        _buildSummaryCard("Avg Score", "${avgScore.toInt()}%", Icons.analytics, Colors.blue, isDark),
        const SizedBox(width: 12),
        _buildSummaryCard("Students", "${classPerformance.length}", Icons.people, Colors.orange, isDark),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.02), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            Text(title, style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildDistributionChart(bool isDark) {
    // Grouping scores: 0-40, 40-75, 75-100
    int low = classPerformance.where((e) => (e['score'] ?? 0) < 40).length;
    int mid = classPerformance.where((e) => (e['score'] ?? 0) >= 40 && (e['score'] ?? 0) < 75).length;
    int high = classPerformance.where((e) => (e['score'] ?? 0) >= 75).length;

    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: PieChart(
        PieChartData(
          sectionsSpace: 4,
          centerSpaceRadius: 40,
          sections: [
            PieChartSectionData(value: low.toDouble(), color: Colors.redAccent, title: "Low", radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            PieChartSectionData(value: mid.toDouble(), color: Colors.orangeAccent, title: "Mid", radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            PieChartSectionData(value: high.toDouble(), color: Colors.greenAccent, title: "High", radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChart(bool isDark) {
    if (classTrends.isEmpty) return const SizedBox(height: 100, child: Center(child: Text("No trend data available")));

    return Container(
      height: 220,
      padding: const EdgeInsets.only(right: 24, top: 20, bottom: 10, left: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.02), blurRadius: 10)],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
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
                  if (idx >= 0 && idx < classTrends.length) {
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 8,
                      child: Text(
                        classTrends[idx]['week'].toString().replaceAll("Week ", "W"),
                        style: TextStyle(
                          color: isDark ? Colors.white38 : Colors.grey.shade500,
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
                  style: TextStyle(color: isDark ? Colors.white24 : Colors.grey.shade400, fontSize: 10),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: classTrends.asMap().entries.map((e) {
                final val = (e.value['score'] ?? 0.0).toDouble();
                return FlSpot(e.key.toDouble(), val);
              }).toList(),
              isCurved: true,
              curveSmoothness: 0.35,
              color: Colors.indigo,
              barWidth: 5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 4,
                  color: Colors.white,
                  strokeWidth: 3,
                  strokeColor: Colors.indigo,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Colors.indigo.withOpacity(0.2),
                    Colors.indigo.withOpacity(0.0),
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

  Widget _buildStudentList(bool isDark) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: classPerformance.length,
      itemBuilder: (context, index) {
        final student = classPerformance[index];
        final score = (student['score'] ?? 0) as num;
        Color scoreColor = score >= 75 ? Colors.green : (score >= 40 ? Colors.orange : Colors.red);

        return InkWell(
          onTap: () => _showStudentDetail(student, isDark),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.01), blurRadius: 4)],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: scoreColor.withOpacity(0.1),
                  child: Text(student['name'][0], style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student['name'], style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      const SizedBox(height: 4),
                      if (student['breakdown'] != null)
                        Row(
                          children: [
                            _buildMiniStat(Icons.calendar_month, "${student['breakdown']['attendance']['percentage']}%", Colors.blue, isDark),
                            const SizedBox(width: 8),
                            _buildMiniStat(Icons.quiz, "${student['breakdown']['quizzes']['percentage']}%", Colors.orange, isDark),
                            const SizedBox(width: 8),
                            _buildMiniStat(Icons.assignment, "${student['breakdown']['assignments']['percentage']}%", Colors.purple, isDark),
                          ],
                        ),
                      Text(student['student_id'], style: TextStyle(color: isDark ? Colors.white38 : Colors.grey.shade600, fontSize: 10)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text("${score.toInt()}%", style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showStudentDetail(dynamic student, bool isDark) {
    final breakdown = student['breakdown'] ?? {};
    final attendance = breakdown['attendance'] ?? {'percentage': 0, 'present': 0, 'total': 0};
    final quizzes = breakdown['quizzes'] ?? {'percentage': 0, 'count': 0};
    final assignments = breakdown['assignments'] ?? {'percentage': 0, 'count': 0};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.white24 : Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  CircleAvatar(radius: 30, backgroundColor: isDark ? Colors.indigo.withOpacity(0.1) : Colors.indigo.shade50, child: Text(student['name'][0], style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.indigo.shade300 : Colors.indigo))),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student['name'], style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      Text("ID: ${student['student_id']}", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600)),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: isDark ? Colors.indigo.withOpacity(0.2) : Colors.indigo.withOpacity(0.1), borderRadius: BorderRadius.circular(15)),
                    child: Text("${(student['score'] as num).toInt()}%", style: TextStyle(color: isDark ? Colors.indigo.shade300 : Colors.indigo, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text("Academic Metrics", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
              const SizedBox(height: 16),
              _buildDetailTile(Icons.calendar_month, "Attendance", "${attendance['percentage']}%", "${attendance['present']}/${attendance['total']} Lectures", Colors.blue, isDark),
              _buildDetailTile(Icons.quiz, "Quizzes", "${quizzes['percentage']}%", "${quizzes['count']} Quizzes Attempted", Colors.orange, isDark),
              _buildDetailTile(Icons.assignment, "Assignments", "${assignments['percentage']}%", "${assignments['count']} Submissions", Colors.purple, isDark),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  child: const Text("Close Report", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailTile(IconData icon, String title, String percentage, String subtitle, Color color, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.1) : color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(isDark ? 0.2 : 0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: isDark ? color.withOpacity(0.8) : color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                Text(subtitle, style: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          Text(percentage, style: TextStyle(color: isDark ? color.withOpacity(0.9) : color, fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, Color color, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 2),
        Text(value, style: TextStyle(fontSize: 10, color: isDark ? Colors.white60 : Colors.grey.shade700, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(errorMessage!, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _loadData, child: const Text("Retry")),
        ],
      ),
    );
  }
}
