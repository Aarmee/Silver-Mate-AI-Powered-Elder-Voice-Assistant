import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'providers/auth_provider.dart';
import 'providers/elder_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/splash_screen.dart';
import 'services/background_service_simple.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Request notification permission first (Android 13+) ──────────────────
  try {
    final notificationStatus = await Permission.notification.request();
    if (notificationStatus.isDenied) {
      print('⚠️ Notification permission denied');
    }
  } catch (e) {
    print('⚠️ Failed to request notification permission: $e');
  }

  // ── Initialize simple reminder service (no foreground mode) ──────────────
  try {
    await SimpleReminderService.initialize();
    await SimpleReminderService.start();
    print('✅ Reminder service started');
  } catch (e) {
    print('⚠️ Reminder service initialization failed: $e');
  }

  runApp(const SilverMateApp());
}

class SilverMateApp extends StatelessWidget {
  const SilverMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ElderProvider()),
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
      ],
      child: MaterialApp(
        title: 'Silver-Mate',
        debugShowCheckedModeBanner: false,
        theme: _theme(),
        home: const SplashScreen(),
      ),
    );
  }

  ThemeData _theme() => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFF1E0A3C),
    colorScheme: const ColorScheme.dark(
      primary:   Color(0xFF7C3AED),
      secondary: Color(0xFFB57BFF),
      surface:   Color(0xFF2D1458),
      error:     Color(0xFFEF4444),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF2D1458),
      foregroundColor: Colors.white,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withOpacity(0.07),
      labelStyle: const TextStyle(color: Colors.white54),
      prefixIconColor: const Color(0xFFB57BFF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 2)),
    ),
  );
}