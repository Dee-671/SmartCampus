import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/teacher_dashboard.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/quiz/upload_quiz_bank_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/theme_manager.dart';
import 'theme/app_colors.dart';
import 'config/app_config.dart';

void main() async {
  debugPrint("🚀 Starting app initialization...");
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint("✅ WidgetsFlutterBinding initialized");
  
  try {
    debugPrint("🔥 Initializing Firebase...");
    // Adding a timeout to Firebase init to prevent stuck splash screen on slow devices
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 10));
    debugPrint("✅ Firebase initialized successfully");
  } catch (e) {
    debugPrint("⚠️ Firebase Initialization Error or Timeout: $e");
    // We continue so the app can still launch its basic features
  }

  debugPrint("🎨 Initializing ThemeManager...");
  await ThemeManager.init();
  debugPrint("✅ ThemeManager initialized");

  debugPrint("⚙️ Initializing AppConfig...");
  await AppConfig.init();
  debugPrint("✅ AppConfig initialized");

  debugPrint("🎬 Running app...");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeMode,
      builder: (context, mode, child) {
        return MaterialApp(
          title: 'Smart Campus',
          navigatorKey: AuthService.navigatorKey,
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primaryBlue,
              brightness: Brightness.light,
              primary: AppColors.primaryBlue,
              secondary: AppColors.secondaryPurple,
              surface: AppColors.lightSurface,
              background: AppColors.lightBg,
            ),
            textTheme: GoogleFonts.interTextTheme(),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.lightSurface,
              foregroundColor: AppColors.lightTextPrimary,
              elevation: 0,
              centerTitle: true,
            ),
            cardTheme: CardThemeData(
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: AppColors.lightSurface,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: const ColorScheme(
              brightness: Brightness.dark,
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              secondary: AppColors.secondaryPurple,
              onSecondary: Colors.white,
              error: AppColors.accentError,
              onError: Colors.white,
              background: AppColors.darkNavy,
              onBackground: AppColors.lightGray,
              surface: AppColors.darkGray,
              onSurface: AppColors.lightGray,
              surfaceVariant: Color(0xFF334155),
              onSurfaceVariant: AppColors.gray,
            ),
            scaffoldBackgroundColor: AppColors.darkNavy,
            cardColor: AppColors.darkGray,
            textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
              bodyLarge: const TextStyle(color: AppColors.lightGray),
              bodyMedium: const TextStyle(color: AppColors.lightGray),
              bodySmall: const TextStyle(color: AppColors.gray),
              labelSmall: const TextStyle(color: AppColors.gray),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.darkNavy,
              foregroundColor: AppColors.lightGray,
              elevation: 0,
              centerTitle: true,
            ),
            cardTheme: CardThemeData(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
              ),
              color: AppColors.darkGray,
            ),
          ),
          home: const SplashScreen(),
          routes: {
            '/login': (context) => const LoginScreen(),
            '/quiz/upload-bank': (context) => const UploadQuizBankScreen(),
          },
        );
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<Map<String, dynamic>> _getAuthState() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool("isLoggedIn") ?? false;
    final String token = prefs.getString("session_token") ?? "";
    final String role = prefs.getString("userRole") ?? "student";
    
    // Ensure user is only logged in if BOTH the flag is true AND the token is present
    return {
      "isLoggedIn": isLoggedIn && token.isNotEmpty, 
      "role": role
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getAuthState(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data!["isLoggedIn"] == true) {
          final String role = snapshot.data!["role"];
          switch (role) {
            case 'admin':
              return const AdminDashboard();
            case 'teacher':
              return const TeacherDashboard();
            case 'student':
            default:
              return const DashboardScreen();
          }
        }

        return const LoginScreen();
      },
    );
  }
}
