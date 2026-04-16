import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/reminder_call_screen.dart';
import 'services/alarm_service.dart';
import 'services/background_service_simple.dart';
import 'widgets/app_theme.dart';

// Single navigator key used by BOTH MaterialApp and SimpleReminderService
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Stored if alarm fires before navigator is ready
String? _pendingPayload;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:          Colors.transparent,
    statusBarIconBrightness: Brightness.dark));  // dark icons for white bg

  await AlarmService.init();

  // Point SimpleReminderService at the same navigator key
  silverMateNavigatorKey = navigatorKey;

  // Pending alarm payload is handled by SplashScreen directly
  // (reads SharedPreferences and clears it before opening ReminderCallScreen)

  runApp(const SilverMateApp());
}

void openMedicineCall(String payload) {
  final nav = navigatorKey.currentState;
  if (nav == null) {
    _pendingPayload = payload;
    return;
  }
  if (SimpleReminderService.screenOpen) return;

  try {
    final data        = jsonDecode(payload) as Map<String, dynamic>;
    final reminderId  = data['reminder_id']   as int?    ?? 0;
    final elderId     = data['elder_id']       as int?    ?? 0;
    final elderName   = data['elder_name']     as String? ?? '';
    final lang        = data['elder_language'] as String? ?? 'hi';
    final medicine    = data['medicine_name']  as String? ?? 'Medicine';
    final time        = data['reminder_time']  as String? ?? '';

    // Cancel the alarm notification so it disappears from the bar
    const MethodChannel('com.example.silvermate_app/alarm')
        .invokeMethod('cancelAlarmNotification');

    SimpleReminderService.screenOpen = true;
    nav.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ReminderCallScreen(
        medicineName: medicine,
        elderName:    elderName,
        elderId:      elderId,
        reminderId:   reminderId,
        time:         time,
        lang:         lang,
      ),
    )).then((_) => SimpleReminderService.screenOpen = false);
  } catch (e) {
    debugPrint('Navigation to ReminderCallScreen failed: $e');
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
    // SimpleReminderService timer DISABLED — native AlarmManager handles all alarms
    // Timer caused double UI (both native MedicineCallActivity + Flutter timer fired)
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Called when app comes to foreground — payload already cleared by ReminderCallScreen
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Intentionally empty — alarm screen is opened by SplashScreen on cold start
    // and by notification tap. Re-reading payload here caused double-open.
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
