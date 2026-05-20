import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../models/student_model.dart';
import '../../models/class_model.dart';
import '../../services/smart_api_service.dart';
import '../../config/app_config.dart';
import '../../utils/validators.dart';
import '../../widgets/blurred_background.dart';

class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  _ManageStudentsScreenState createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final SmartApiService _apiService = SmartApiService();
  final TextEditingController searchController = TextEditingController();
  List<Student> students = [];
  List<Student> filteredStudents = [];
  List<ClassModel> classList = [];

  bool isLoading = true;
  String? selectedClass;
  String userRole = 'teacher'; // Default to safest

  @override
  void initState() {
    super.initState();
    _loadRole();
    _loadStudents();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userRole = prefs.getString('userRole')?.toLowerCase() ?? 'teacher';
    });
  }

  Future<void> _loadStudents() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      // Load Students with cache-busting
      final studentRes = await _apiService.get("${AppConfig.adminStudents}?t=$timestamp");
      final studentData = json.decode(studentRes.body);
      
      // Load Classes with cache-busting
      final classRes = await _apiService.get("${AppConfig.adminClassesList}?t=$timestamp");
      final classData = json.decode(classRes.body);
      
      if (studentData['status'] == 'success') {
        final List<dynamic> sList = studentData['data'] ?? [];
        final List<dynamic> cList = (classData['status'] == 'success') ? (classData['data'] ?? []) : [];
        
        if (mounted) {
          setState(() {
            students = sList.map((item) => Student.fromJson(item)).toList();
            classList = cList.map((item) => ClassModel.fromJson(item)).toList();
            _applyFilters();
            isLoading = false;
          });
        }
      } else {
        throw Exception(studentData['message'] ?? "Failed to load data");
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }


  void _applyFilters() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredStudents = students.where((s) {
        final matchesQuery = s.name.toLowerCase().contains(query) ||
            s.rollNumber.toLowerCase().contains(query);
        
        bool matchesClass = selectedClass == null;
        if (selectedClass != null) {
          String studentClass = s.classId.trim();
          if (studentClass.isEmpty || studentClass.toUpperCase() == 'N/A' || studentClass.toUpperCase() == 'UNASSIGNED') {
             studentClass = 'Unassigned';
          }
          matchesClass = (studentClass == selectedClass);
        }
        return matchesQuery && matchesClass;
      }).toList();
    });
  }

  void _filterStudents(String query) {
    _applyFilters();
  }

  void _showAddEditDialog({Student? student}) {
    final nameController = TextEditingController(text: student?.name ?? "");
    final rollController = TextEditingController(text: (student?.rollNumber == 'NO ROLL' || student?.rollNumber == 'null') ? '' : (student?.rollNumber ?? ""));
    final deptController = TextEditingController(text: (student?.department == 'N/A' || student?.department == 'General') ? '' : (student?.department ?? ""));
    final classController = TextEditingController(text: (student?.classId == 'N/A') ? '' : (student?.classId ?? ""));
    final emailController = TextEditingController(text: student?.email ?? "");
    final passwordController = TextEditingController();

    bool obscurePassword = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            title: Text(student == null ? "Add Student" : "Edit Student",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDialogField(nameController, "Full Name", Icons.person_outline, isDark),
                  const SizedBox(height: 12),
                  _buildDialogField(emailController, "Email Address", Icons.email_outlined, isDark),
                  const SizedBox(height: 12),
                  _buildDialogField(rollController, "Roll Number", Icons.numbers_outlined, isDark),
                  const SizedBox(height: 12),
                  _buildDialogField(deptController, "Department/Course", Icons.school_outlined, isDark),
                  const SizedBox(height: 12),
                  const SizedBox(height: 12),
                  // Class ID Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: classList.any((c) => c.className == classController.text) ? classController.text : null,
                        isExpanded: true,
                        hint: Text("Select Class", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
                        dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        items: classList.map((c) => DropdownMenuItem(
                          value: c.className,
                          child: Text(c.className, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                        )).toList(),
                        onChanged: (val) => setDialogState(() => classController.text = val ?? ""),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      labelText: student == null ? "Password" : "New Password",
                      hintText: student == null ? "Default: password123" : "********",
                      helperText: student == null ? "Required for login" : "Only fill to reset password",
                      labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
                      hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.grey.shade400),
                      helperStyle: TextStyle(color: isDark ? Colors.indigo.shade300 : Colors.indigo.shade700),
                      prefixIcon: Icon(Icons.lock_outline, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, color: isDark ? Colors.white38 : Colors.grey),
                        onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ],
              ),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("Cancel", style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final email = emailController.text.trim();
                  final roll = rollController.text.trim();
                  final dept = deptController.text.trim();
                  final classId = classController.text.trim();
                  final password = passwordController.text.trim();

                  if (name.isEmpty || roll.isEmpty || email.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Name, Email, and Roll No are required")),
                    );
                    return;
                  }

                  final nameError = InputValidators.validateName(name);
                  final emailError = InputValidators.validateEmail(email);
                  
                  if (nameError != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nameError)));
                    return;
                  }
                  if (emailError != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(emailError)));
                    return;
                  }

                  Navigator.pop(context);
                  setState(() => isLoading = true);
                  
                  try {
                    if (student == null) {
                      final res = await _apiService.post(AppConfig.adminAddUser, {
                        'name': name,
                        'email': email,
                        'password': password.isNotEmpty ? password : 'password123',
                        'role': 'student',
                        'student_id': roll,
                        'course': dept,
                        'class_id': classId,
                        'semester': '1'
                      });
                      final data = json.decode(res.body);
                      if (data['status'] != 'success') throw Exception(data['message']);
                    } else {
                      final payload = {
                        'user_id': student.userId,
                        'name': name,
                        'email': email,
                        'roll_number': roll,
                        'department': dept,
                        'class_id': classId,
                      };
                      if (password.isNotEmpty) {
                        payload['password'] = password;
                      }
                      final res = await _apiService.post(AppConfig.adminUpdateUser, payload);
                      final data = json.decode(res.body);
                      if (data['status'] != 'success') throw Exception(data['message']);
                    }
                    
                    await _loadStudents();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(student == null ? "Student Added" : "Student Updated"), backgroundColor: Colors.green),
                    );
                  } catch (e) {
                    setState(() => isLoading = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Action failed: $e"), backgroundColor: Colors.red),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(student == null ? "Add" : "Update", style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  bool get _isAdmin => userRole == 'admin';

  Widget _buildDialogField(TextEditingController controller, String label, IconData icon, bool isDark) {
    return TextField(
      controller: controller,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
        prefixIcon: Icon(icon, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  void _confirmDelete(Student student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
        title: const Text("Confirm Delete"),
        content: Text("Are you sure you want to delete ${student.name}? This will also delete their user account."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => isLoading = true);
              
              try {
                final res = await _apiService.get("${AppConfig.adminDeleteUser}?user_id=${student.userId}");
                final data = json.decode(res.body);
                if (data['status'] != 'success') throw Exception(data['message']);
                
                await _loadStudents();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Student deleted successfully"), backgroundColor: Colors.red),
                );
              } catch (e) {
                setState(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Delete failed: $e"), backgroundColor: Colors.red),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddEditClassDialog({ClassModel? classItem}) {
    final nameController = TextEditingController(text: classItem?.className ?? "");
    final batchController = TextEditingController(text: classItem?.batch ?? "");
    int selectedSemester = classItem?.semester ?? 6; // Default to 6 as requested

    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Text(classItem == null ? "Add New Class" : "Edit Class",
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(nameController, "Class Name (e.g. MCA-1)", Icons.class_outlined, isDark),
              const SizedBox(height: 12),
              _buildDialogField(batchController, "Batch (e.g. 2023-28)", Icons.calendar_month_outlined, isDark),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setInnerState) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: selectedSemester,
                      isExpanded: true,
                      dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      items: [1, 2, 3, 4, 5, 6, 7, 8].map((s) => DropdownMenuItem(
                        value: s,
                        child: Text("Semester $s", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                      )).toList(),
                      onChanged: (val) {
                        setInnerState(() => selectedSemester = val!);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          actions: [
            if (classItem != null)
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  setState(() => isLoading = true);
                  try {
                    final res = await _apiService.delete("${AppConfig.adminDeleteClass}?id=${classItem.id}");
                    final data = json.decode(res.body);
                    if (data['status'] != 'success') throw Exception(data['message']);
                    await _loadStudents();
                  } catch (e) {
                    setState(() => isLoading = false);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
                  }
                },
                child: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
              ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final batch = batchController.text.trim();
                if (name.isEmpty) return;

                Navigator.pop(context);
                setState(() => isLoading = true);
                try {
                  dynamic res;
                  if (classItem == null) {
                    res = await _apiService.post(AppConfig.adminAddClass, {'class_name': name, 'batch': batch, 'semester': selectedSemester});
                  } else {
                    res = await _apiService.post(AppConfig.adminUpdateClass, {'id': classItem.id, 'class_name': name, 'batch': batch, 'semester': selectedSemester});
                  }
                  
                  final data = json.decode(res.body);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(data['message'] ?? "Action successful"),
                        backgroundColor: data['status'] == 'success' ? Colors.green : Colors.red,
                      )
                    );
                  }
                  
                  await _loadStudents();
                } catch (e) {
                  if (mounted) {
                    setState(() => isLoading = false);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Action failed: $e"), backgroundColor: Colors.red));
                  }
                }
              },
              child: Text(classItem == null ? "Add" : "Update"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildClassGrid() {
    final List<ClassModel> displayClasses = List.from(classList);
    
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.0,
      ),
      itemCount: displayClasses.length + 1,
      itemBuilder: (context, index) {
        if (index == displayClasses.length) {
          // Add Class Card
          return InkWell(
            onTap: _isAdmin ? () => _showAddEditClassDialog() : null,
            borderRadius: BorderRadius.circular(24),
            child: _isAdmin ? Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.indigo.withOpacity(0.3), width: 2, style: BorderStyle.solid),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_circle_outline, color: Colors.indigo, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    "Add New Class",
                    style: GoogleFonts.poppins(color: Colors.indigo, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ) : const SizedBox.shrink(),
          );
        }

        final classItem = displayClasses[index];
        final classId = classItem.className;
        final count = classItem.studentCount;
        final batch = classItem.batch ?? "No Batch";
        
        final List<List<Color>> gradients = [
          [Colors.indigo.shade400, Colors.indigo.shade700],
          [Colors.blue.shade400, Colors.blue.shade700],
          [Colors.teal.shade400, Colors.teal.shade700],
          [Colors.purple.shade400, Colors.purple.shade700],
          [Colors.blueGrey.shade400, Colors.blueGrey.shade700],
        ];
        final gradient = gradients[index % gradients.length];

        return InkWell(
          onTap: () {
            setState(() {
              selectedClass = classId;
              _applyFilters();
            });
          },
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: gradient.last.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.class_rounded, color: Colors.white70, size: 28),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Text(
                        classId,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Session: $batch",
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      "Semester: ${classItem.semester}",
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "$count Students",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isAdmin && classId != 'Unassigned' && classItem.id != "0")
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 22),
                    tooltip: "Edit Class",
                    onPressed: () => _showAddEditClassDialog(classItem: classItem),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          selectedClass == null ? "Manage Students" : "Class: $selectedClass",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold)
        ),
        leading: selectedClass != null 
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() {
                selectedClass = null;
                _applyFilters();
              }),
            )
          : null,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        actions: [
          IconButton(icon: Icon(Icons.refresh, color: isDark ? Colors.white70 : Colors.indigo), onPressed: _loadStudents)
        ],
      ),
      extendBodyBehindAppBar: true,
      body: BlurredBackground(
        child: Column(
          children: [
            const SizedBox(height: 100), // Spacing for transparent AppBar
            Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: _filterStudents,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                hintText: "Search by name or roll number...",
                hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.indigo),
                filled: true,
                fillColor: isDark ? const Color(0xFF1E293B).withOpacity(0.8) : Colors.white.withOpacity(0.8),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade100),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Colors.indigo, width: 1),
                ),
              ),
            ),
          ),
          if (selectedClass != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  Text(
                    "Showing ${filteredStudents.length} Students",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
                : selectedClass == null && searchController.text.isEmpty
                    ? _buildClassGrid()
                    : filteredStudents.isEmpty
                        ? Center(child: Text("No students found", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey)))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: filteredStudents.length,
                            itemBuilder: (context, index) {
                              final student = filteredStudents[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B).withOpacity(0.8) : Colors.white.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.03),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  onTap: () => _showAddEditDialog(student: student),
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.indigo.shade50,
                                    child: Text(
                                      student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
                                      style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(
                                    student.name,
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : Colors.black87,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Roll: ${student.rollNumber}",
                                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
                                      ),
                                      Text(
                                        student.email ?? 'No Email',
                                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_note_rounded, color: Colors.blue),
                                        onPressed: () => _showAddEditDialog(student: student),
                                      ),
                                      if (_isAdmin)
                                      IconButton(
                                        icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                                        onPressed: () => _confirmDelete(student),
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
      ),
      floatingActionButton: _isAdmin ? FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
      ) : null,
    );
  }
}
