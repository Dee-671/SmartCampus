import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/timetable_model.dart';
import '../../models/announcement_model.dart';
import '../../services/timetable_api_service.dart';
import '../../services/announcement_service.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final TimetableApiService _timetableService = TimetableApiService();
  final AnnouncementService _announcementService = AnnouncementService();

  List<TimetableEntry> _timetable = [];
  List<AnnouncementModel> _announcements = [];
  bool _isLoading = true;
  final List<String> _weekDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
  late String _selectedDay;
  String _userRole = 'student';
  int? _selectedSemester;

  @override
  void initState() {
    super.initState();
    final now = DateFormat('EEEE').format(DateTime.now());
    _selectedDay = _weekDays.contains(now) ? now : _weekDays.first;
    _initializeFilters();
  }

  Future<void> _initializeFilters() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userRole = prefs.getString("userRole") ?? "student";
      if (_userRole == 'student') {
        _selectedSemester = prefs.getInt("userSemester");
      } else {
        _selectedSemester = prefs.getInt("teacher_timetable_semester");
      }
    });
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _userRole == 'teacher' 
            ? _timetableService.fetchTeacherTimetable(semester: _selectedSemester) 
            : _timetableService.fetchStudentTimetable(semester: _selectedSemester),
        _announcementService.fetchAnnouncements(),
      ]);
      
      if (mounted) {
        setState(() {
          _timetable = results[0] as List<TimetableEntry>;
          _announcements = (results[1] as List<AnnouncementModel>).where((a) => a.type == 'General' || a.type == 'Academic' || a.priority != 'Normal').toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSemester(int? sem) async {
    final prefs = await SharedPreferences.getInstance();
    if (sem != null) {
      if (_userRole == 'teacher') {
        await prefs.setInt("teacher_timetable_semester", sem);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Weekly Schedule", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        actions: [
          IconButton(
            onPressed: _fetchData,
            icon: Icon(Icons.refresh, color: isDark ? Colors.white : Colors.black87),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSemesterFilter(isDark),
          _buildDaySelector(isDark),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _buildTimetableList(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildSemesterFilter(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).cardColor,
      child: Row(
        children: [
          Icon(Icons.school_outlined, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text(
            "Semester:",
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  value: _selectedSemester,
                  isExpanded: true,
                  hint: const Text("Select Semester"),
                  items: List.generate(8, (i) => i + 1).map((s) => DropdownMenuItem<int?>(
                      value: s,
                      child: Text("Semester $s"),
                    )).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedSemester = val;
                      _fetchData();
                    });
                    _saveSemester(val);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector(bool isDark) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(vertical: 16),
      color: Theme.of(context).cardColor,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _weekDays.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
          final day = _weekDays[index];
          final bool isSelected = day == _selectedDay;
          return GestureDetector(
            onTap: () => setState(() => _selectedDay = day),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              width: 80,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: isSelected 
                    ? LinearGradient(
                        colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                  color: isSelected ? null : (isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).scaffoldBackgroundColor),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected ? [BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))] : null,
                ),
                child: Text(
                  day.substring(0, 3),
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
                  ),
                ),
              ),
          );
        },
      ),
    );
  }

  Widget _buildTimetableList(bool isDark) {
    final daySlots = _timetable.where((s) => s.day == _selectedDay).toList();

    if (daySlots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 80, color: isDark ? Colors.white10 : Colors.grey.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text("No classes scheduled for $_selectedDay", style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: daySlots.length,
      itemBuilder: (context, index) {
        final slot = daySlots[index];
        final announcements = _announcements.where((a) {
          return a.content.toLowerCase().contains(slot.subject.toLowerCase()) || 
                 a.title.toLowerCase().contains(slot.subject.toLowerCase());
        }).toList();

        return _buildSlotCard(slot, announcements, isDark);
      },
    );
  }

  Widget _buildSlotCard(TimetableEntry slot, List<AnnouncementModel> announcements, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 105,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(isDark ? 0.15 : 0.08),
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    slot.startTime, 
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black87),
                    textAlign: TextAlign.center,
                  ),
                  Text("to", style: GoogleFonts.inter(fontSize: 10, color: isDark ? Colors.white38 : Colors.grey)),
                  Text(
                    slot.endTime, 
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black87),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slot.subject,
                                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : Colors.black87),
                              ),
                              if (_userRole == 'teacher')
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      "Class: ${slot.classId}",
                                      style: GoogleFonts.inter(
                                        fontSize: 11, 
                                        fontWeight: FontWeight.bold, 
                                        color: isDark ? Theme.of(context).colorScheme.primary.withOpacity(0.8) : Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                        if (announcements.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(isDark ? 0.2 : 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.campaign, size: 14, color: Colors.orange),
                                const SizedBox(width: 4),
                                Text("Update", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      slot.teacher ?? "Faculty",
                      style: GoogleFonts.inter(color: isDark ? Colors.white38 : Colors.grey.shade600, fontSize: 14),
                    ),
                    if (announcements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...announcements.map((a) => Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: a.priority == 'Critical' ? Colors.red.withOpacity(isDark ? 0.15 : 0.05) : Colors.amber.withOpacity(isDark ? 0.15 : 0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: a.priority == 'Critical' ? Colors.red.withOpacity(0.2) : Colors.amber.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: a.priority == 'Critical' ? Colors.red : Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(child: Text(a.title, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: a.priority == 'Critical' ? (isDark ? Colors.red.shade300 : Colors.red) : (isDark ? Colors.orange.shade300 : Colors.orange.shade800)))),
                          ],
                        ),
                      )).toList(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
