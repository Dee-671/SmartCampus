import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class AuthService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Clears all local session data and redirects to the login screen.
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("session_token");

    if (token != null && token.isNotEmpty) {
      try {
        final uri = Uri.parse('${AppConfig.baseUrl}auth/logout');
        await http.post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      } catch (e) {
        debugPrint("Logout API call failed: $e");
      }
    }
    
    // Clear only authentication-related data to preserve 'Remember Me' settings
    await prefs.remove("isLoggedIn");
    await prefs.remove("session_token");
    await prefs.remove("studentId");
    await prefs.remove("userRole");
    await prefs.remove("userName");
    await prefs.remove("expires_at");

    // Navigate to Login while clearing the navigation stack
    navigatorKey.currentState?.pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  }

  /// Helper to check if the session is still locally valid
  static Future<bool> isSessionValid() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool("isLoggedIn") ?? false;
    final String token = prefs.getString("session_token") ?? "";
    return isLoggedIn && token.isNotEmpty;
  }

  /// Shows a global error popup message
  static void showErrorDialog(String title, String message) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
