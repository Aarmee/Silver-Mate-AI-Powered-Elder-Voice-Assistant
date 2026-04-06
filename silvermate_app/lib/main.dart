import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/medicine_call_screen.dart';
import 'services/alarm_service.dart';
import 'widgets/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Stored if alarm fires before navigator is ready
String? _pendingPayload;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:          Colors.transparent,
    statusBarIconBrightness: Brightness.light));

  await AlarmService.init();

  // Check if there's a pending alarm payload from native
  // (set when elder taps Accept in MedicineCallActivity)
  final pending = await AlarmService.getPendingPayload();
  if (pending != null && pending.isNotEmpty) {
    _pendingPayload = pending;
  }

  runApp(const SilverMateApp());
}

void openMedicineCall(String payload) {
  final nav = navigatorKey.currentState;
  if (nav == null) {
    _pendingPayload = payload;
    return;
  }
  try {
    nav.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => MedicineCallScreen.fromJson(payload),
    ));
  } catch (e) {
    debugPrint('Navigation to MedicineCallScreen failed: $e');
  }
}

class SilverMateApp extends StatefulWidget {
  const SilverMateApp({super.key});

  @override
  State<SilverMateApp> createState() => _SilverMateAppState();
}

class _SilverMateAppState extends State<SilverMateApp>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Called when app comes to foreground
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      // Check if native stored a payload while we were in background
      final payload = await AlarmService.getPendingPayload();
      if (payload != null && payload.isNotEmpty) {
        openMedicineCall(payload);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
      ],
      child: MaterialApp(
        title:                     'Silver-Mate',
        debugShowCheckedModeBanner: false,
        theme:                     AppTheme.theme,
        navigatorKey:              navigatorKey,
        builder: (ctx, child) {
          // Open pending alarm after first frame
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_pendingPayload != null) {
              final p = _pendingPayload!;
              _pendingPayload = null;
              openMedicineCall(p);
            }
          });
          return child!;
        },
        home: const SplashScreen(),
      ),
    );
  }
}
