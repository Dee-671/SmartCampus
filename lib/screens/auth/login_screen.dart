import 'dart:convert';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_app/screens/auth/signup_screen.dart';
import 'package:my_app/screens/dashboard/dashboard_screen.dart';
import 'package:my_app/screens/teacher_dashboard.dart';
import 'package:my_app/screens/admin/admin_dashboard.dart';
import 'package:my_app/screens/auth/forgot_password_screen.dart';
import 'package:my_app/config/app_config.dart';
import 'package:my_app/utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;
  bool isPasswordVisible = false;
  bool rememberMe = false;
  int _logoTapCount = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      rememberMe = prefs.getBool("rememberMe") ?? false;
      if (rememberMe) {
        emailController.text = prefs.getString("savedEmail") ?? "";
        passwordController.text = prefs.getString("savedPassword") ?? "";
      }
    });
  }

  void _showIpSettings() {
    final controller = TextEditingController(text: AppConfig.customDevIp);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Server Settings", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("To connect your phone to your PC:", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("1. On your PC, open Command Prompt (cmd)", style: TextStyle(fontSize: 12)),
            const Text("2. Type 'ipconfig' and press Enter", style: TextStyle(fontSize: 12)),
            const Text("3. Find 'IPv4 Address' (e.g. 192.168.x.x)", style: TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
            const Text("Enter that IP address below:", style: TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "e.g. 192.168.1.5",
                prefixIcon: const Icon(Icons.computer),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.withOpacity(0.05),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await AppConfig.setCustomIp(controller.text.trim());
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save & Apply"),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    bool isAutoRepair = message.contains("AUTO-REPAIRED");
    bool isConnectionError = title.contains("Connection") || message.contains("SocketException");
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: AlertDialog(
          backgroundColor: Theme.of(context).cardColor.withOpacity(0.9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (isAutoRepair ? Colors.green : Colors.red).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isAutoRepair ? Icons.check_circle : (isConnectionError ? Icons.wifi_off_rounded : Icons.error_rounded), 
                  color: isAutoRepair ? Colors.green : Colors.redAccent,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isAutoRepair ? "System Fixed" : title, 
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isConnectionError 
                  ? "We couldn't reach the server. This usually happens if your Phone and PC are not on the same Wi-Fi or if the IP address is incorrect." 
                  : message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8)),
              ),
              if (isConnectionError) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.withOpacity(0.2)),
                  ),
                  child: const Column(
                    children: [
                      _TroubleItem(icon: Icons.wifi, text: "Check SAME Wi-Fi connection"),
                      _TroubleItem(icon: Icons.computer, text: "Verify XAMPP/Apache is Running"),
                      _TroubleItem(icon: Icons.settings_ethernet, text: "Ensure PC IP is correct"),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            if (isConnectionError) 
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showIpSettings();
                },
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20)),
                child: const Text("Update IP", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: isAutoRepair ? Colors.green : Colors.indigo, 
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text("Got it", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) return;
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("${AppConfig.baseUrl}${AppConfig.login}"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "email": emailController.text.trim(),
          "password": passwordController.text,
        }),
      ).timeout(const Duration(seconds: 15));

      final sanitized = _sanitizeResponse(response.body);
      Map<String, dynamic> data;
      
      try {
        data = json.decode(sanitized);
      } catch (e) {
        // If it's not JSON, it might be a PHP error or 404
        String errorSnippet = response.body.length > 500 ? response.body.substring(0, 500) + "..." : response.body;
        _showErrorDialog("Server Error", "The server returned an invalid response. This usually happens when the backend crashes.\n\nRaw Response:\n$errorSnippet");
        return;
      }

      if (data["success"] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool("isLoggedIn", true);
        await prefs.setBool("rememberMe", rememberMe);
        
        if (rememberMe) {
          await prefs.setString("savedEmail", emailController.text.trim());
          await prefs.setString("savedPassword", passwordController.text);
        } else {
          await prefs.remove("savedEmail");
          await prefs.remove("savedPassword");
        }

        final userData = data["data"];
        await prefs.setString("studentId", userData["user_id"].toString());
        await prefs.setString("userName", userData["name"] ?? "User");
        await prefs.setString("session_token", userData["token"] ?? "");
        await prefs.setString("userRole", userData["role"]?.toString().toLowerCase() ?? "student");
        
        // Future-proofing: Save specific record IDs if they exist
        if (userData["teacher_record_id"] != null) {
          await prefs.setString("teacherId", userData["teacher_record_id"].toString());
        }
        if (userData["student_record_id"] != null) {
          await prefs.setString("studentRecordId", userData["student_record_id"].toString());
        }

        await prefs.setString("userClass", userData["class_id"]?.toString() ?? "");
        await prefs.setInt("userSemester", int.tryParse(userData["semester"]?.toString() ?? "1") ?? 1);

        if (!mounted) return;
        final role = userData["role"]?.toString().toLowerCase();
        Widget dashboard = role == 'admin' ? const AdminDashboard() : (role == 'teacher' ? const TeacherDashboard() : const DashboardScreen());
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => dashboard));
      } else {
        _showErrorDialog("Login Failed", data["message"] ?? "Invalid credentials");
      }
    } catch (e) {
      _showErrorDialog("Connection Error", "Details: $e");
      // Automatically prompt to update IP if it's a socket exception
      if (e.toString().contains("SocketException") || e.toString().contains("Connection refused")) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _showIpSettings();
        });
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _sanitizeResponse(String body) {
    if (body.startsWith('\uFEFF')) body = body.substring(1);
    
    // Look for JSON object
    int start = body.indexOf('{');
    int end = body.lastIndexOf('}');
    
    if (start != -1 && end != -1 && end > start) {
      return body.substring(start, end + 1);
    }
    
    // Fallback: If it contains HTML error tags, we might want to know
    if (body.contains('<br />') || body.contains('<b>Fatal error</b>')) {
      return body.trim();
    }
    
    return body.trim();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      body: Stack(
        children: [
          // Original Background
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/dashboard_bg.png'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.45), BlendMode.darken),
                  ),
                ),
              ),
            ),
          ),

          // Removed settings icon as requested

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () { if (++_logoTapCount >= 5) { _logoTapCount = 0; _showIpSettings(); } },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const CircleAvatar(radius: 45, backgroundColor: Colors.white, backgroundImage: AssetImage('assets/gndu_logo.png')),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text("Student Login", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                    const Text("Welcome to Smart Campus", style: TextStyle(fontSize: 16, color: Colors.white)),
                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                      ),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: emailController,
                            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                            decoration: InputDecoration(
                              labelText: 'Email',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: passwordController,
                            obscureText: !isPasswordVisible,
                            style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(icon: Icon(isPasswordVisible ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => isPasswordVisible = !isPasswordVisible)),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    child: Checkbox(
                                      value: rememberMe,
                                      activeColor: Colors.blue,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                      onChanged: (value) => setState(() => rememberMe = value!),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text("Remember Me", style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black54)),
                                ],
                              ),
                              TextButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                                child: const Text("Forgot Password?", style: TextStyle(fontSize: 13, color: Colors.blue, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : login,
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                              child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("LOGIN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Don't have an account? ", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                              GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpScreen())),
                                child: const Text("Sign Up", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TroubleItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _TroubleItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.blueAccent),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
