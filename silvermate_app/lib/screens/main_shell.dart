// lib/screens/main_shell.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../providers/reminder_provider.dart';
import '../services/alarm_service.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 1. Request exact alarm + battery optimization permissions
      //    (shows system dialog if not yet granted — safe to call every login)
      await AlarmService.requestPermissions(context);

      // 2. Sync reminders from backend
      final provider = context.read<ReminderProvider>();
      await provider.sync(widget.elder.id);

      // 3. Schedule exact alarms via native Android AlarmManager
      if (provider.reminders.isNotEmpty) {
        await AlarmService.scheduleAll(widget.elder, provider.reminders);
      }

      debugPrint(
          '✅ ${provider.reminders.length} alarms scheduled for ${widget.elder.name}');
    });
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
