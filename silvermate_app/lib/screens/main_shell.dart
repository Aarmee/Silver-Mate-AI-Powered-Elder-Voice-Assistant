// lib/screens/main_shell.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/elder.dart';
import '../providers/reminder_provider.dart';
import '../services/alarm_service.dart';
import '../services/background_service_simple.dart';
import '../config/app_config.dart';
import '../widgets/app_theme.dart';
import 'reminders_tab.dart';
import 'home_tab.dart';
import 'profile_tab.dart';

class MainShell extends StatefulWidget {
  final Elder elder;
  const MainShell({super.key, required this.elder});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 1;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initialSetup();
      // Auto-refresh reminders every 10 seconds
      // Picks up new reminders set by caregiver in dashboard
      _refreshTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _refreshReminders(),
      );
    });
  }

  Future<void> _initialSetup() async {
    // 1. Request alarm permissions
    await AlarmService.requestPermissions(context);

    // 2. Show one-time notification setup guide
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getBool('sm_notif_guide_shown') ?? false;
    if (!shown && mounted) {
      await prefs.setBool('sm_notif_guide_shown', true);
      _showNotificationGuide();
    }

    // 3. Sync reminders from backend
    final provider = context.read<ReminderProvider>();
    await provider.sync(widget.elder.id);

    // 4. Save context for SimpleReminderService timer
    await SimpleReminderService.saveContext(
      elderId:   widget.elder.id,
      elderName: widget.elder.name,
      elderLang: widget.elder.language,
      baseUrl:   AppConfig.baseUrl,
    );

    // 5. Schedule exact alarms via native Android AlarmManager
    if (provider.reminders.isNotEmpty) {
      await AlarmService.scheduleAll(widget.elder, provider.reminders);
    }

    debugPrint('✅ ${provider.reminders.length} alarms scheduled for ${widget.elder.name}');
  }

  Future<void> _refreshReminders() async {
    if (!mounted) return;
    final provider = context.read<ReminderProvider>();
    final oldCount = provider.reminders.length;

    await provider.sync(widget.elder.id);

    // Reschedule alarms if reminder list changed
    if (provider.reminders.length != oldCount) {
      debugPrint('🔄 Reminders updated: $oldCount → ${provider.reminders.length}');
      if (provider.reminders.isNotEmpty) {
        await AlarmService.scheduleAll(widget.elder, provider.reminders);
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _showNotificationGuide() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Text('💊', style: TextStyle(fontSize: 24)),
          SizedBox(width: 8),
          Text('Enable Alarm Alerts',
            style: TextStyle(color: AppColors.textHi,
              fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        content: const Text(
          'For medicine reminders to ring when the phone is locked:\n\n'
          '1. Tap "Open Settings" below\n'
          '2. Set notification importance to "Urgent"\n'
          '3. Enable "Show on lock screen"\n\n'
          'This is a one-time setup.',
          style: TextStyle(color: AppColors.textMd, fontSize: 14, height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later',
              style: TextStyle(color: AppColors.textLo))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await const MethodChannel('com.example.silvermate_app/alarm')
                    .invokeMethod('openNotificationSettings');
              } catch (_) {}
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.violet),
            child: const Text('Open Settings')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: _tab,
        children: [
          RemindersTab(elder: widget.elder),
          HomeTab(
              elder: widget.elder,
              onTabChange: (i) => setState(() => _tab = i)),
          ProfileTab(elder: widget.elder),
        ],
      ),
      bottomNavigationBar: SmBottomNav(
        current: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}
