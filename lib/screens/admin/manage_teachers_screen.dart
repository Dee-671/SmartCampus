import 'package:flutter/material.dart';
import 'dart:convert';
import '../../models/teacher_model.dart';
import '../../services/smart_api_service.dart';
import '../../config/app_config.dart';
import '../../utils/validators.dart';
import '../../widgets/blurred_background.dart';

class ManageTeachersScreen extends StatefulWidget {
  const ManageTeachersScreen({super.key});

  @override
  _ManageTeachersScreenState createState() => _ManageTeachersScreenState();
}

class _ManageTeachersScreenState extends State<ManageTeachersScreen> {
  final SmartApiService _apiService = SmartApiService();
  List<Teacher> teachers = [];
  List<Teacher> filteredTeachers = [];
  TextEditingController searchController = TextEditingController();
  String selectedDepartment = 'All';
  bool isLoading = true;
  List<Map<String, dynamic>> subjectsList = [];
  List<String> classesList = [];

  @override
  void initState() {
    super.initState();
    _loadTeachers();
    _loadSubjects();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final res = await _apiService.get(AppConfig.audienceContext);
      final data = json.decode(res.body);
      if (data['success'] == true) {
        setState(() {
          classesList = List<String>.from(data['data']['classes'] ?? []).toSet().toList();
        });
      }
    } catch (e) {
      print("Error loading classes: $e");
    }
  }

  Future<void> _loadSubjects() async {
    try {
      final res = await _apiService.get(AppConfig.adminSubjectsList);
      final data = json.decode(res.body);
      if (data['status'] == 'success') {
        setState(() {
          subjectsList = List<Map<String, dynamic>>.from(data['data']);
        });
      }
    } catch (e) {
      print("Error loading subjects: $e");
    }
  }

  Future<void> _loadTeachers() async {
    setState(() => isLoading = true);
    try {
      final response = await _apiService.get(AppConfig.adminTeachers);
      final data = json.decode(response.body);
      
      if (data['status'] == 'success') {
        final List<dynamic> list = data['data'];
        setState(() {
          teachers = list.map((item) => Teacher.fromJson(item)).toList();
          _applyFilters();
          isLoading = false;
        });
      } else {
        throw Exception(data['message'] ?? "Failed to load teachers");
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
    setState(() {
      filteredTeachers = teachers.where((t) {
        final matchesSearch = searchController.text.isEmpty ||
            t.name.toLowerCase().contains(searchController.text.toLowerCase()) ||
            t.email.toLowerCase().contains(searchController.text.toLowerCase()) ||
            (t.assignments?.toLowerCase().contains(searchController.text.toLowerCase()) ?? false);
            
        final matchesDept = selectedDepartment == 'All' || t.department == selectedDepartment;
        
        return matchesSearch && matchesDept;
      }).toList();
    });
  }

  Widget _buildDepartmentFilters(bool isDark) {
    if (teachers.isEmpty) return const SizedBox.shrink();
    
    final depts = ['All', ...teachers.map((t) => t.department).where((d) => d.isNotEmpty).toSet().toList()..sort()];
    
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: depts.length,
        itemBuilder: (context, index) {
          final dept = depts[index];
          final isSelected = selectedDepartment == dept;
          
          return GestureDetector(
            onTap: () {
              setState(() => selectedDepartment = dept);
              _applyFilters();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isSelected 
                    ? Colors.indigo 
                    : (isDark ? const Color(0xFF1E293B).withOpacity(0.8) : Colors.white.withOpacity(0.8)),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: isSelected ? Colors.indigo : (isDark ? Colors.white10 : Colors.transparent),
                ),
                boxShadow: isSelected ? [
                  BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))
                ] : [],
              ),
              child: Center(
                child: Text(
                  dept,
                  style: TextStyle(
                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddEditDialog({Teacher? teacher}) {
    final nameController = TextEditingController(text: teacher?.name ?? "");
    final emailController = TextEditingController(text: teacher?.email ?? "");
    final deptController = TextEditingController(text: teacher?.department ?? "");
    final roleController = TextEditingController(text: teacher?.role ?? "Teacher");
    final passwordController = TextEditingController();
    final studentIdController = TextEditingController();
    final classIdController = TextEditingController();

    bool obscurePassword = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final currentRole = roleController.text.toLowerCase();
          
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            title: Text(teacher == null ? "Add User" : "Edit User",
                style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDialogField(nameController, "Full Name", Icons.person_outline, isDark),
                  const SizedBox(height: 12),
                  _buildDialogField(emailController, "Email Address", Icons.email_outlined, isDark),
                  const SizedBox(height: 12),
                  _buildDialogField(deptController, currentRole == 'student' ? "Course / Dept" : "Department", Icons.business_outlined, isDark),
                  const SizedBox(height: 12),
                  
                  DropdownButtonFormField<String>(
                    value: roleController.text.isNotEmpty ? 
                      (roleController.text[0].toUpperCase() + roleController.text.substring(1).toLowerCase()) : "Teacher",
                    items: ["Teacher", "Student"].map((r) => DropdownMenuItem(
                      value: r,
                      child: Text(r, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                    )).toList(),
                    onChanged: (val) => setDialogState(() => roleController.text = val!),
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      labelText: "Role",
                      labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
                      prefixIcon: Icon(Icons.badge_outlined, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  
                  if (currentRole == 'student') ...[
                    const SizedBox(height: 12),
                    _buildDialogField(studentIdController, "Student ID / Roll No", Icons.numbers_outlined, isDark),
                    const SizedBox(height: 12),
                    _buildDialogField(classIdController, "Class ID (e.g. MCA-2)", Icons.class_outlined, isDark),
                  ],

                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      labelText: teacher == null ? "Initial Password" : "New Password",
                      hintText: teacher == null ? "Default: password123" : "********",
                      helperText: teacher == null ? "Required for login" : "Only fill to reset password",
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
                  if (nameController.text.isEmpty || emailController.text.isEmpty) return;
                  
                  final nameError = InputValidators.validateName(nameController.text);
                  final emailError = InputValidators.validateEmail(emailController.text);
                  
                  if (nameError != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nameError)));
                    return;
                  }
                  if (emailError != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(emailError)));
                    return;
                  }
                  
                  final role = roleController.text.trim().toLowerCase();
                  
                  Navigator.pop(context);
                  setState(() => isLoading = true);
                  
                  try {
                    if (teacher == null) {
                      // Add new
                      final payload = {
                        'name': nameController.text.trim(),
                        'email': emailController.text.trim(),
                        'role': role,
                        'department': deptController.text.trim(),
                      };
                      
                      if (role == 'student') {
                        if (studentIdController.text.isNotEmpty) payload['student_id'] = studentIdController.text.trim();
                        if (classIdController.text.isNotEmpty) payload['class_id'] = classIdController.text.trim();
                      } else {
                        payload['teacher_id'] = 'T' + DateTime.now().millisecondsSinceEpoch.toString().substring(8);
                      }
                      
                      if (passwordController.text.isNotEmpty) {
                        payload['password'] = passwordController.text.trim();
                      }
                      
                      final res = await _apiService.post(AppConfig.adminAddUser, payload);
                      final data = json.decode(res.body);
                      if (data['status'] != 'success') throw Exception(data['message']);
                    } else {
                      // Update existing
                      final payload = {
                        'user_id': teacher.userId,
                        'name': nameController.text.trim(),
                        'email': emailController.text.trim(),
                        'role': role,
                        'department': deptController.text.trim(),
                      };
                      if (passwordController.text.isNotEmpty) {
                        payload['password'] = passwordController.text.trim();
                      }
                      final res = await _apiService.post(AppConfig.adminUpdateUser, payload);
                      final data = json.decode(res.body);
                      if (data['status'] != 'success') throw Exception(data['message']);
                    }
                    
                    await _loadTeachers();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(teacher == null ? "User Added" : "User Updated"), backgroundColor: Colors.green),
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
                child: Text(teacher == null ? "Add" : "Update", style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        }
      ),
    );
  }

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

  void _confirmDelete(Teacher teacher) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: Text("Are you sure you want to delete ${teacher.name}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => isLoading = true);
              try {
                final res = await _apiService.get("${AppConfig.adminDeleteUser}?user_id=${teacher.userId}");
                final data = json.decode(res.body);
                if (data['status'] != 'success') throw Exception(data['message']);
                
                await _loadTeachers();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Teacher removed successfully"), backgroundColor: Colors.red),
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

  void _showAssignSubjectDialog(Teacher teacher) {
    String? selectedSubjectId;
    String? selectedClassId;
    bool isCustomClass = false;
    bool isCustomSubject = false;
    final classController = TextEditingController();
    final subjectNameController = TextEditingController();
    final subjectCodeController = TextEditingController();
    bool isAssigning = false;
    bool isAddingSubject = false;

    final List<String> classOptions = [...classesList, 'Add New...'];

    // Add a fake item for Add New Subject
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Re-calculate this inside the builder so it picks up updates from _loadSubjects()
          final subjectsDropdownItems = [...subjectsList, {'id': 'add_new', 'name': '+ Add New Subject', 'code': 'NEW'}];
          
          return AlertDialog(
          title: Text("Assign Subject to ${teacher.name}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isCustomSubject)
                  DropdownButtonFormField<String>(
                    value: (subjectsDropdownItems.any((s) => s['id'].toString() == selectedSubjectId)) 
                      ? selectedSubjectId 
                      : null,
                    items: subjectsDropdownItems.map((s) => DropdownMenuItem(
                      value: s['id'].toString(),
                      child: Text(s['id'] == 'add_new' ? s['name'].toString() : "${s['name']} (${s['code']})"),
                    )).toList(),
                    onChanged: (val) {
                      if (val == 'add_new') {
                        setDialogState(() {
                          isCustomSubject = true;
                          selectedSubjectId = null;
                        });
                      } else {
                        setDialogState(() => selectedSubjectId = val);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: "Select Subject",
                      hintText: "Select or add new",
                    ),
                  ),
                if (isCustomSubject) ...[
                  TextField(
                    controller: subjectNameController,
                    decoration: const InputDecoration(labelText: "New Subject Name"),
                  ),
                  TextField(
                    controller: subjectCodeController,
                    decoration: const InputDecoration(labelText: "New Subject Code"),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => setDialogState(() => isCustomSubject = false),
                        child: const Text("Cancel"),
                      ),
                      ElevatedButton(
                        onPressed: isAddingSubject ? null : () async {
                          final sName = subjectNameController.text.trim();
                          final sCode = subjectCodeController.text.trim();
                          if (sName.isEmpty || sCode.isEmpty) return;
                          
                          setDialogState(() => isAddingSubject = true);
                          try {
                            final res = await _apiService.post(AppConfig.adminAddSubject, {
                              'name': sName,
                              'code': sCode,
                            });
                            final data = json.decode(res.body);
                            if (data['status'] == 'success') {
                              await _loadSubjects();
                              
                              // Use the returned ID if available, otherwise find by code
                              String? newId = data['id']?.toString();
                              if (newId == null) {
                                final newSub = subjectsList.firstWhere(
                                  (s) => s['code'].toString().toUpperCase() == sCode.toUpperCase(), 
                                  orElse: () => subjectsList.last
                                );
                                newId = newSub['id'].toString();
                              }

                              setDialogState(() {
                                isAddingSubject = false;
                                isCustomSubject = false;
                                selectedSubjectId = newId;
                              });
                            } else {
                              throw Exception(data['message']);
                            }
                          } catch (e) {
                            setDialogState(() => isAddingSubject = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to add subject: $e")));
                          }
                        },
                        child: isAddingSubject ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text("Save Subject"),
                      )
                    ],
                  )
                ],
                const SizedBox(height: 16),
                if (!isCustomClass)
                  DropdownButtonFormField<String>(
                    value: selectedClassId,
                    items: classOptions.map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    )).toList(),
                    onChanged: (val) {
                      if (val == 'Add New...') {
                        setDialogState(() {
                          isCustomClass = true;
                          selectedClassId = null;
                        });
                      } else {
                        setDialogState(() {
                          selectedClassId = val;
                          classController.text = val!;
                        });
                      }
                    },
                    decoration: const InputDecoration(labelText: "Select Class"),
                  ),
                if (isCustomClass) ...[
                  TextField(
                    controller: classController,
                    decoration: const InputDecoration(labelText: "Enter Custom Class ID"),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setDialogState(() {
                        isCustomClass = false;
                        selectedClassId = null;
                        classController.clear();
                      }),
                      child: const Text("Pick from List"),
                    ),
                  )
                ]
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: (selectedSubjectId == null || isAssigning || isCustomSubject) ? null : () async {
                final finalClassId = classController.text.trim();
                if (finalClassId.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please provide a Class ID")));
                  return;
                }
                
                setDialogState(() => isAssigning = true);
                try {
                  final res = await _apiService.post(AppConfig.adminAssignSubject, {
                    'teacher_db_id': teacher.teacherDbId,
                    'subject_id': selectedSubjectId,
                    'class_id': finalClassId,
                  });
                  final data = json.decode(res.body);
                  if (data['status'] == 'success') {
                    if (mounted) Navigator.pop(context);
                    await _loadTeachers();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Subject assigned successfully"), backgroundColor: Colors.green));
                  } else {
                    throw Exception(data['message']);
                  }
                } catch (e) {
                  setDialogState(() => isAssigning = false);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Assignment failed: $e"), backgroundColor: Colors.red));
                }
              },
              child: isAssigning ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text("Assign"),
            ),
          ],
        );
      },
    ),
  );
}

  void _confirmUnassign(Teacher teacher, String assignmentId, String label) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Unassign Subject"),
        content: Text("Are you sure you want to unassign '$label' from ${teacher.name}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _unassignSubject(assignmentId);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Unassign", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _unassignSubject(String assignmentId) async {
    setState(() => isLoading = true);
    try {
      final res = await _apiService.get("${AppConfig.adminUnassignSubject}?id=$assignmentId");
      final data = json.decode(res.body);
      if (data['status'] == 'success') {
        await _loadTeachers();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Subject unassigned successfully"), backgroundColor: Colors.green));
      } else {
        throw Exception(data['message']);
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Unassign failed: $e"), backgroundColor: Colors.red));
    }
  }

  void _showTeacherDetails(Teacher teacher) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            CircleAvatar(
              backgroundImage: NetworkImage(teacher.profilePic),
              radius: 50,
            ),
            const SizedBox(height: 16),
            Text(
              teacher.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              teacher.department,
              style: TextStyle(fontSize: 16, color: Colors.indigo[700], fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              teacher.email,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const Divider(height: 40, thickness: 1, indent: 20, endIndent: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                children: [
                  const Icon(Icons.assignment_ind_rounded, color: Colors.orange),
                  const SizedBox(width: 10),
                  const Text(
                    "Assigned Classes & Subjects",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Expanded(
              child: teacher.assignments == null || teacher.assignments!.isEmpty
                  ? Center(
                      child: Text(
                        "No subjects assigned yet",
                        style: TextStyle(color: Colors.grey[400], fontStyle: FontStyle.italic),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: teacher.assignments!.split(',').length,
                      itemBuilder: (context, index) {
                        final assignment = teacher.assignments!.split(',')[index];
                        final String assignmentId = teacher.assignmentIds.length > index ? teacher.assignmentIds[index] : '';
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade100),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.book_rounded, color: Colors.orange, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  assignment.trim(),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (assignmentId.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                                  onPressed: () {
                                    Navigator.pop(context); // Close sheet first
                                    _confirmUnassign(teacher, assignmentId, assignment.trim());
                                  },
                                  tooltip: "Unassign Subject",
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Close", style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Manage Teachers", 
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          )
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTeachers,
            tooltip: "Refresh List",
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: BlurredBackground(
        child: Column(
          children: [
            const SizedBox(height: 100),
            Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              onChanged: (_) => _applyFilters(),
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                hintText: "Search teachers by name or email...",
                hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
                prefixIcon: Icon(Icons.search, color: isDark ? Colors.indigo.shade300 : Colors.indigo),
                filled: true,
                fillColor: isDark ? const Color(0xFF1E293B).withOpacity(0.8) : Colors.white.withOpacity(0.8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
                ),
              ),
            ),
          ),
          _buildDepartmentFilters(isDark),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
                : filteredTeachers.isEmpty
                    ? Center(child: Text("No teachers found", style: TextStyle(color: isDark ? Colors.white38 : Colors.grey)))
                    : RefreshIndicator(
                        onRefresh: _loadTeachers,
                        color: Colors.indigo,
                        child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredTeachers.length,
                        itemBuilder: (context, index) {
                          final teacher = filteredTeachers[index];
                          return Card(
                            color: isDark ? const Color(0xFF1E293B).withOpacity(0.8) : Colors.white.withOpacity(0.8),
                            elevation: isDark ? 0 : 2,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: ListTile(
                                onTap: () => _showTeacherDetails(teacher),
                                leading: CircleAvatar(
                                  backgroundImage: NetworkImage(teacher.profilePic),
                                  radius: 25,
                                ),
                                title: Text(teacher.name, 
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black87,
                                  )
                                ),
                                subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.business_center_outlined, size: 12, color: Colors.indigo),
                                          const SizedBox(width: 4),
                                          Text(teacher.department, style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 12)),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(teacher.email, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                      if (teacher.assignments != null && teacher.assignments!.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.shade50,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: Colors.orange.shade100),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.book_online_outlined, size: 12, color: Colors.orange),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  teacher.assignments!,
                                                  style: const TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.w500),
                                                  overflow: TextOverflow.ellipsis,
                                                  maxLines: 2,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 6),
                                        Text("No subjects assigned", style: TextStyle(fontSize: 11, color: Colors.grey.shade400, fontStyle: FontStyle.italic)),
                                      ],
                                    ],
                                  ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') _showAddEditDialog(teacher: teacher);
                                    if (value == 'delete') _confirmDelete(teacher);
                                    if (value == 'assign') _showAssignSubjectDialog(teacher);
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(value: 'edit', child: Text("Edit Profile")),
                                    const PopupMenuItem(value: 'assign', child: Text("Assign Subjects")),
                                    const PopupMenuItem(value: 'delete', child: Text("Remove Teacher", style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
          ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.person_add_rounded, color: Colors.white),
      ),
    );
  }
}
