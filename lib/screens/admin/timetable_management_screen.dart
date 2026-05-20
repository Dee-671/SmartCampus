import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/smart_api_service.dart';
import '../../config/app_config.dart';

class TimetableManagementScreen extends StatefulWidget {
  const TimetableManagementScreen({super.key});

  @override
  _TimetableManagementScreenState createState() => _TimetableManagementScreenState();
}

class _TimetableManagementScreenState extends State<TimetableManagementScreen> {
  final SmartApiService _apiService = SmartApiService();
  
  bool _isLoading = true;
  List<String> classes = [];
  List<Map<String, dynamic>> subjects = [];
  List<Map<String, dynamic>> teachers = [];
  
  final List<String> days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"];
  List<String> timeSlots = [];

  String? selectedClass;
  int _selectedSemester = 6; // Default to 6 as requested
  
  // Storage for the timetable, key: "day-timeSlot"
  // Value: {"subject_id": id, "subject_name": name, "teacher_id": id, "teacher_name": name}
  Map<String, Map<String, dynamic>> timetableData = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Load Audience Context (Classes and Subjects)
      final contextResponse = await _apiService.get(AppConfig.audienceContext);
      final contextData = json.decode(contextResponse.body);
      
      if (contextData['success'] == true) {
        classes = List<String>.from(contextData['data']['classes'] ?? []).toSet().toList();
        classes.remove("MCA"); // As requested, remove generic MCA if present
        var rawSubjects = contextData['data']['subjects'] ?? [];
        subjects = List<Map<String, dynamic>>.from(rawSubjects.map((s) => {
          "id": s['id'],
          "name": s['name']
        }));
      }

      // 2. Load Teachers
      final teachersResponse = await _apiService.get(AppConfig.adminTeachersList);
      final teachersData = json.decode(teachersResponse.body);
      if (teachersData['status'] == 'success') {
        var rawTeachers = teachersData['data'] ?? [];
        teachers = List<Map<String, dynamic>>.from(rawTeachers.map((t) => {
          "id": t['teacher_db_id'], // Correct ID for timetable table
          "name": t['name']
        }));
      }

      // 3. Load Time Slots
      final slotsResponse = await _apiService.get(AppConfig.timetableSlots);
      final slotsData = json.decode(slotsResponse.body);
      if (slotsData['success'] == true) {
        timeSlots = List<Map<String, dynamic>>.from(slotsData['data'])
            .map((s) => s['slot_name'].toString())
            .toList();
      }

      if (classes.isNotEmpty) {
        selectedClass = classes.first;
        await _loadTimetableForClass(selectedClass!, _selectedSemester);
      }
    } catch (e) {
      print("Error loading initial data: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadTimetableForClass(String classId, int semester) async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.get("${AppConfig.timetableAdminClass}?class_id=$classId&semester=$semester");
      final data = json.decode(response.body);
      
      if (data['success'] == true) {
        Map<String, Map<String, dynamic>> freshData = {};
        for (var slot in data['data']) {
          String slotTime = slot['time_slot'];
          if (!timeSlots.contains(slotTime)) {
            timeSlots.add(slotTime);
          }
          
          String key = "${slot['day']}::${slotTime}";
          freshData[key] = {
            "subject_id": slot['subject_id'],
            "subject_name": slot['subject_name'],
            "teacher_id": slot['teacher_id'],
            "teacher_name": slot['teacher_name']
          };
        }
        // Basic sorting to keep slots logical
        // Time-based sorting for slots (e.g. "09:00 - 10:00")
        timeSlots.sort((a, b) {
          try {
            // Smart sort: Convert to 24h for comparison
            int toMinutes(String s) {
              String t = s.split('-')[0].trim();
              int hour = int.parse(t.split(':')[0]);
              int min = int.parse(t.split(':')[1]);
              // Heuristic: 1-7 are PM, 8-12 are AM
              if (hour >= 1 && hour <= 7) hour += 12;
              return hour * 60 + min;
            }
            return toMinutes(a).compareTo(toMinutes(b));
          } catch (e) {
            return a.compareTo(b);
          }
        });
        
        setState(() {
          timetableData = freshData;
        });
      }
    } catch (e) {
      print("Error loading timetable: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTimetable() async {
    if (selectedClass == null) return;
    
    setState(() => _isLoading = true);
    try {
      List<Map<String, dynamic>> slots = [];
      timetableData.forEach((key, value) {
        var parts = key.split('::');
        if (parts.length >= 2) {
          slots.add({
            "day": parts[0],
            "time_slot": parts[1],
            "subject_id": value['subject_id'],
            "teacher_id": value['teacher_id']
          });
        }
      });

      final response = await _apiService.post(AppConfig.timetableAdminSave, {
        "class_id": selectedClass,
        "semester": _selectedSemester,
        "slots": slots
      });
      
      final data = json.decode(response.body);
      if (data['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Timetable published successfully!"), backgroundColor: Colors.green),
        );
        await _loadTimetableForClass(selectedClass!, _selectedSemester);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Save failed"), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEditCellDialog(String day, String slot) {
    Map<String, dynamic>? currentSlot = timetableData["$day::$slot"];
    
    dynamic selectedSubjectId = currentSlot?['subject_id'];
    dynamic selectedTeacherId = currentSlot?['teacher_id'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text("Schedule for $day ($slot)"),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Select Subject:", style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<dynamic>(
                value: subjects.firstWhere(
                  (s) => s['id'].toString() == selectedSubjectId.toString(),
                  orElse: () => {"id": null},
                )['id'],
                isExpanded: true,
                hint: const Text("Select Subject"),
                items: subjects.map((s) => DropdownMenuItem(value: s['id'], child: Text(s['name']))).toList(),
                onChanged: (val) => setDialogState(() => selectedSubjectId = val),
              ),
              const SizedBox(height: 20),
              const Text("Select Teacher:", style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<dynamic>(
                value: teachers.firstWhere(
                  (t) => t['id'].toString() == selectedTeacherId.toString(),
                  orElse: () => {"id": null},
                )['id'],
                isExpanded: true,
                hint: const Text("Select Teacher"),
                items: teachers.map((t) => DropdownMenuItem(value: t['id'], child: Text(t['name']))).toList(),
                onChanged: (val) => setDialogState(() => selectedTeacherId = val),
              ),
              if (currentSlot != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextButton.icon(
                    onPressed: () => setDialogState(() {
                      selectedSubjectId = null;
                      selectedTeacherId = null;
                    }),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text("Clear Slot", style: TextStyle(color: Colors.red)),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                if (selectedSubjectId != null && selectedTeacherId != null) {
                  final subject = subjects.firstWhere(
                    (s) => s['id'].toString() == selectedSubjectId.toString(),
                    orElse: () => {"id": null, "name": "Unknown"},
                  );
                  final teacher = teachers.firstWhere(
                    (t) => t['id'].toString() == selectedTeacherId.toString(),
                    orElse: () => {"id": null, "name": "Unknown"},
                  );

                  // Check if teacher is already assigned 4 times on this day
                  int dailyCount = 0;
                  timetableData.forEach((k, v) {
                    if (k.startsWith("$day::") && k != "$day::$slot") {
                      if (v['teacher_id'].toString() == selectedTeacherId.toString()) {
                        dailyCount++;
                      }
                    }
                  });

                  if (dailyCount >= 4) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("${teacher['name']} already has 4 lectures on $day. Cannot assign more!"), backgroundColor: Colors.redAccent),
                    );
                    return;
                  }

                  setState(() {
                    timetableData["$day::$slot"] = {
                      "subject_id": selectedSubjectId,
                      "subject_name": subject['name'],
                      "teacher_id": selectedTeacherId,
                      "teacher_name": teacher['name'],
                    };
                  });
                  Navigator.pop(context);
                } else if (selectedSubjectId == null || selectedTeacherId == null) {
                  // If both cleared, remove
                  if (selectedSubjectId == null && selectedTeacherId == null) {
                    setState(() => timetableData.remove("$day::$slot"));
                    Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Both subject and teacher are required")));
                  }
                }
              },
              child: const Text("Confirm"),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTimeSlotDialog() {
    TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 10, minute: 0);

    final List<String> suggested = [
      "09:00 - 10:00", "10:00 - 11:00", "11:00 - 12:00", 
      "12:00 - 01:00", "01:00 - 02:00", "02:00 - 03:00", 
      "03:00 - 04:00", "04:00 - 05:00"
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Add New Session Time"),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Quick Add Suggested:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: suggested.map((s) => ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 10)),
                    backgroundColor: Colors.indigo.withOpacity(0.05),
                    onPressed: () => _submitNewSlot(s),
                  )).toList(),
                ),
                const SizedBox(height: 24),
                const Text("Custom Time Range:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Text("Start", style: TextStyle(fontSize: 11)),
                          const SizedBox(height: 4),
                          OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(context: context, initialTime: startTime);
                              if (picked != null) setDialogState(() => startTime = picked);
                            },
                            child: Text(startTime.format(context)),
                          ),
                        ],
                      ),
                    ),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text("-")),
                    Expanded(
                      child: Column(
                        children: [
                          const Text("End", style: TextStyle(fontSize: 11)),
                          const SizedBox(height: 4),
                          OutlinedButton(
                            onPressed: () async {
                              final picked = await showTimePicker(context: context, initialTime: endTime);
                              if (picked != null) setDialogState(() => endTime = picked);
                            },
                            child: Text(endTime.format(context)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                final String range = "${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')} - ${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}";
                _submitNewSlot(range);
              },
              child: const Text("Add Slot"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitNewSlot(String slotName) async {
    if (timeSlots.contains(slotName)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Slot already exists!")));
      return;
    }
    
    Navigator.pop(context);
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.post(AppConfig.timetableAddSlot, {"slot_name": slotName});
      final data = json.decode(res.body);
      if (data['success'] == true) {
        await _loadInitialData();
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to add slot: $e")));
    }
  }

  void _showEditTimeSlotDialog(String oldSlot) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Manage Time Slot"),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text("You are managing the slot: $oldSlot\n\nNote: Direct editing is disabled to maintain data integrity. Please delete and recreate if you need to change the time."),
        actions: [
          TextButton(
            onPressed: () {
              // Delete Logic
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Delete Slot?"),
                  content: Text("This will remove the entire row for '$oldSlot' and all scheduled classes in it. Proceed?"),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                    TextButton(
                      onPressed: () => _deleteTimeSlot(oldSlot),
                      child: const Text("Delete", style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
          const Spacer(),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }

  void _deleteTimeSlot(String slot) async {
    Navigator.pop(context); // Close confirm dialog
    Navigator.pop(context); // Close edit dialog
    
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.post(AppConfig.timetableDeleteSlot, {"slot_name": slot});
      final data = json.decode(res.body);
      if (data['success'] == true) {
        await _loadInitialData();
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Timetable Management", 
          style: TextStyle(
            fontWeight: FontWeight.bold, 
            color: isDark ? Colors.white : Colors.black87,
            letterSpacing: -0.5,
          )
        ),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        centerTitle: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _saveTimetable,
              icon: const Icon(Icons.publish_rounded, size: 18),
              label: const Text("Publish"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
        : Column(
            children: [
              // Selectors Row
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                child: Row(
                  children: [
                    // Class Selector
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedClass,
                            isExpanded: true,
                            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                            hint: Text("Class", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => selectedClass = val);
                                _loadTimetableForClass(val, _selectedSemester);
                              }
                            },
                            items: classes.map((c) => DropdownMenuItem(
                              value: c, 
                              child: Text(c, style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                fontSize: 13,
                                color: isDark ? Colors.white : Colors.black87,
                              ))
                            )).toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Semester Selector
                    Expanded(
                      flex: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _selectedSemester,
                            isExpanded: true,
                            dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedSemester = val);
                                if (selectedClass != null) {
                                  _loadTimetableForClass(selectedClass!, val);
                                }
                              }
                            },
                            items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(
                              value: s, 
                              child: Text("Sem $s", style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                fontSize: 13,
                                color: isDark ? Colors.white : Colors.black87,
                              ))
                            )).toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Timetable Grid with Better Styling
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        columnSpacing: 30,
                        headingRowHeight: 60,
                        dataRowHeight: 80,
                        headingRowColor: WidgetStateProperty.all(isDark ? Colors.indigo.withOpacity(0.15) : Colors.indigo.shade50),
                        horizontalMargin: 20,
                        border: TableBorder(
                          verticalInside: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade100),
                          horizontalInside: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade100),
                        ),
                        columns: [
                          DataColumn(label: Text("Time Slot", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.indigo.shade300 : Colors.indigo))),
                          ...days.map((day) => DataColumn(label: Text(day, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.indigo.shade300 : Colors.indigo)))),
                        ],
                        rows: timeSlots.map((slot) {
                          return DataRow(
                            cells: [
                              DataCell(
                                SizedBox(
                                  width: 90,
                                  child: Text(
                                    slot, 
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold, 
                                      fontSize: 11,
                                      color: isDark ? Colors.white70 : Colors.grey.shade700,
                                    )
                                  ),
                                ),
                              ),
                              ...days.map((day) {
                                Map<String, dynamic>? slotData = timetableData["$day::$slot"];
                                return DataCell(
                                  InkWell(
                                    onTap: () => _showEditCellDialog(day, slot),
                                    child: Container(
                                      alignment: Alignment.center,
                                      width: 140,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: slotData != null 
                                          ? Colors.indigo.withOpacity(isDark ? 0.2 : 0.05) 
                                          : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            slotData?['subject_name'] ?? "---",
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: slotData != null 
                                                ? (isDark ? Colors.white : Colors.indigo.shade800) 
                                                : (isDark ? Colors.white54 : Colors.grey.shade300),
                                              fontWeight: slotData != null ? FontWeight.bold : FontWeight.normal,
                                            ),
                                          ),
                                          if (slotData != null)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 4),
                                              child: Text(
                                                slotData['teacher_name']?.toString() ?? "N/A",
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10, 
                                                  color: isDark ? Colors.indigo.shade200 : Colors.indigo.shade400,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 20, color: Colors.indigo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Tap on any cell to manage schedule. Changes are saved only after publishing.", 
                          style: TextStyle(
                            color: isDark ? Colors.indigo.shade200 : Colors.indigo.shade900, 
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          )
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTimeSlotDialog,
        backgroundColor: Colors.indigo,
        icon: const Icon(Icons.more_time, color: Colors.white),
        label: const Text("Add Time Slot", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
