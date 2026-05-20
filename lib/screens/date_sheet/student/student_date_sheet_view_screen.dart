import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/date_sheet_model.dart';
import '../../../services/date_sheet_service.dart';

class StudentDateSheetViewScreen extends StatefulWidget {
  const StudentDateSheetViewScreen({super.key});

  @override
  State<StudentDateSheetViewScreen> createState() => _StudentDateSheetViewScreenState();
}

class _StudentDateSheetViewScreenState extends State<StudentDateSheetViewScreen> {
  final DateSheetService _service = DateSheetService();
  late Future<List<DateSheet>> _dateSheetsFuture;
  int? _selectedSemester;

  @override
  void initState() {
    super.initState();
    _initSemesterAndLoad();
  }

  Future<void> _initSemesterAndLoad() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedSemester = prefs.getInt("userSemester");
    });
    _loadData();
  }

  Future<void> _loadData() async {
    await _service.clearCache();
    setState(() {
      _dateSheetsFuture = _service.fetchDateSheets(semester: _selectedSemester);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text('Exam Schedule'),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSemesterSelector(isDark),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _loadData();
                await _dateSheetsFuture;
              },
              child: FutureBuilder<List<DateSheet>>(
                future: _dateSheetsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return _buildErrorState(snapshot.error.toString());
                  }

                  final dateSheets = snapshot.data ?? [];
                  if (dateSheets.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: dateSheets.length,
                    itemBuilder: (context, index) {
                      final ds = dateSheets[index];
                      return _buildDateSheetSection(ds);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSemesterSelector(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.filter_list, size: 20, color: isDark ? Colors.indigoAccent : Colors.indigo),
          const SizedBox(width: 12),
          const Text(
            "Filter by Semester:",
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isDark ? Colors.white10 : Colors.grey[300]!),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  value: _selectedSemester,
                  isExpanded: true,
                  hint: const Text("Select Semester"),
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: 0,
                      child: Text("All Published"),
                    ),
                    ...List.generate(8, (index) => index + 1).map((sem) => DropdownMenuItem<int?>(
                      value: sem,
                      child: Text("Semester $sem"),
                    )),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedSemester = val;
                      _loadData();
                    });
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.redAccent),
            const SizedBox(height: 24),
            const Text(
              'Unable to load exam schedule.',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Error: $error',
              style: const TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Please check your internet connection and verify the API URL in app_config.dart.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_available_outlined, size: 100, color: Colors.grey[300]),
            const SizedBox(height: 24),
            const Text(
              'No exam schedule available yet.',
              style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check back later for updates.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSheetSection(DateSheet ds) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(top: 16, bottom: 8),
          decoration: BoxDecoration(
            color: isDark ? Colors.indigo.withOpacity(0.2) : Colors.indigo.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${ds.examType} - ${ds.course} (Semester ${ds.semester})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.indigoAccent : Colors.indigo,
            ),
          ),
        ),
        FutureBuilder<DateSheet>(
          future: _service.fetchDateSheetDetails(ds.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            }
            if (!snapshot.hasData) return const SizedBox();
            
            final details = snapshot.data!;
            return Column(
              children: details.entries.map((e) => _buildExamCard(e, ds.examType)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildExamCard(DateSheetEntry entry, String examType) {
    final DateTime examDate = DateTime.parse(entry.examDate);
    final DateTime now = DateTime.now();
    final bool isToday = DateFormat('yyyy-MM-dd').format(examDate) == DateFormat('yyyy-MM-dd').format(now);
    final bool isUpcoming = examDate.isAfter(now) && !isToday;
    
    Color statusColor;
    String statusLabel;
    
    if (isToday) {
      statusColor = Colors.orange[700]!;
      statusLabel = 'TODAY';
    } else if (isUpcoming) {
      statusColor = Colors.green[700]!;
      statusLabel = 'UPCOMING';
    } else {
      statusColor = Colors.grey[600]!;
      statusLabel = 'COMPLETED';
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: isToday ? 8 : 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isToday ? BorderSide(color: statusColor, width: 2) : (isDark ? const BorderSide(color: Colors.white10) : BorderSide.none),
      ),
      child: InkWell(
        onTap: () {}, // Future expansion
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '📘 Subject: ${entry.subjectName}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 20,
                runSpacing: 10,
                children: [
                  _infoItem(Icons.calendar_today_outlined, 'Date', DateFormat('dd MMM yyyy').format(examDate)),
                  _infoItem(Icons.access_time, 'Time', '${entry.startTime} - ${entry.endTime}'),
                  _infoItem(Icons.location_on_outlined, 'Room', entry.room),
                  _infoItem(Icons.label_outline, 'Type', examType),
                ],
              ),
              if (entry.status == 'Rescheduled')
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.red, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'UPDATED: ${entry.previousTiming ?? "Timing changed"}',
                          style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoItem(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: Theme.of(context).brightness == Brightness.dark ? Colors.white60 : Colors.grey[500])),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)),
          ],
        ),
      ],
    );
  }
}
