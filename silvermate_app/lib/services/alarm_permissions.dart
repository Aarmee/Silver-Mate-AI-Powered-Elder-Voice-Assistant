import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests all permissions needed for lock-screen alarms.
/// Call this once after elder logs in.
class AlarmPermissions {

  static Future<void> requestAll(BuildContext context) async {
    // 1. Notification permission (Android 13+)
    final notif = await Permission.notification.status;
    if (!notif.isGranted) {
      await Permission.notification.request();
    }

    // 2. Exact alarms (Android 12+)
    final exact = await Permission.scheduleExactAlarm.status;
    if (!exact.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }

    // 3. Ignore battery optimization — opens system settings
    final battery = await Permission.ignoreBatteryOptimizations.status;
    if (!battery.isGranted) {
      if (context.mounted) {
        // Show dialog explaining why
        final ok = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF1C1638),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: const Text('Allow Background Alarms',
              style: TextStyle(color: Colors.white,
                  fontSize: 20, fontWeight: FontWeight.w800)),
            content: const Text(
              'To ring medicine alarms even when the phone is locked or '
              'another app is open, Silver-Mate needs to run in the background.\n\n'
              'Tap "Allow" to open Battery settings — set Silver-Mate to '
              '"Unrestricted" or "No restrictions".',
              style: TextStyle(color: Color(0xFF9C94C0),
                  fontSize: 15, height: 1.6)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Skip',
                    style: TextStyle(color: Color(0xFF9C94C0)))),
              GestureDetector(
                onTap: () => Navigator.pop(context, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      Color(0xFFE8A020), Color(0xFFB57A10)]),
                    borderRadius: BorderRadius.circular(12)),
                  child: const Text('Allow',
                    style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w800)))),
            ],
          ),
        );
        if (ok == true) {
          await Permission.ignoreBatteryOptimizations.request();
        }
      }
    }
  }
}
