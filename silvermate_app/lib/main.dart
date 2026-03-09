// lib/main.dart
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/elder_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/splash_screen.dart';
import 'services/background_service_simple.dart';
import 'config/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Request notification permission on Android 13+
  await Permission.notification.request();

  // Start background reminder service
  await SimpleReminderService.start();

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
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.lightTheme, // Use light theme for both
        themeMode: ThemeMode.light,
        home: const SplashScreen(),
      ),
    );
  }
}