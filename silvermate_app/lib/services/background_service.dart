import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const _kReminderChannelId = 'silvermate_reminders';
const _kReminderChannelName = 'Medicine Reminders';
const _kAssistantChannelId = 'silvermate_assistant';
const _kFgNotifId = 1000;

@pragma('vm:entry-point')
Future<void> onBackgroundServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final notifPlugin = FlutterLocalNotificationsPlugin();
  final tts = FlutterTts();

  await notifPlugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((_) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((_) {
      service.setAsBackgroundService();
    });

    service.on('stopService').listen((_) {
      service.stopSelf();
    });

    service.setForegroundNotificationInfo(
      title: "Silver-Mate Active",
      content: "Listening for medicine reminders...",
    );
  }

  Timer.periodic(const Duration(minutes: 1), (_) async {
    await _checkReminders(notifPlugin, tts);
  });

  await _checkReminders(notifPlugin, tts);
}

Future<void> _checkReminders(
  FlutterLocalNotificationsPlugin notif,
  FlutterTts tts,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final elderId = prefs.getInt('sm_eid');
    final baseUrl =
        prefs.getString('sm_base_url') ?? 'http://10.0.2.2:8000';

    if (elderId == null) return;

    final res = await http
        .get(
          Uri.parse('$baseUrl/api/reminders/sync/$elderId'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) return;

    // Validate JSON response
    dynamic jsonData;
    try {
      jsonData = jsonDecode(res.body);
    } catch (e) {
      return; // Invalid JSON, skip silently
    }

    // Ensure it's a list
    if (jsonData is! List) return;

    final List reminders = jsonData;
    final now = DateTime.now();
    final hhmm =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    for (final r in reminders) {
      if (r is! Map) continue; // Skip invalid items
      if (!(r['is_active'] ?? true)) continue;

      final reminderTimeRaw = r['reminder_time'];
      if (reminderTimeRaw == null || reminderTimeRaw is! String) continue;

      final reminderTime = reminderTimeRaw.length >= 5 
          ? reminderTimeRaw.substring(0, 5) 
          : reminderTimeRaw;

      if (reminderTime == hhmm) {
        final medicineName =
            r['medicine_name']?.toString() ?? 'your medicine';

        await notif.show(
          r['id'] ?? now.millisecond,
          '💊 Medicine Time!',
          'Time to take $medicineName',
          NotificationDetails(
            android: AndroidNotificationDetails(
              _kReminderChannelId,
              _kReminderChannelName,
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );

        final lang = prefs.getString('sm_elang') ?? 'en';

        const locales = {
          'hi': 'hi-IN',
          'en': 'en-IN',
          'mr': 'mr-IN',
          'gu': 'gu-IN',
          'ta': 'ta-IN',
          'te': 'te-IN',
        };

        await tts.setLanguage(locales[lang] ?? 'en-IN');
        await tts.speak(
          'It is time to take your $medicineName.',
        );
      }
    }
  } catch (_) {
    // Never crash background isolate
  }
}

class BackgroundServiceManager {
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();
    final notifPlugin = FlutterLocalNotificationsPlugin();

    // ── Create notification channels FIRST ───────────────────────────────────
    final android =
        notifPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          _kReminderChannelId,
          _kReminderChannelName,
          importance: Importance.max,
        ),
      );

      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          _kAssistantChannelId,
          'Silver-Mate Assistant',
          importance: Importance.defaultImportance,
        ),
      );
    }

    // ── Configure service with proper notification ───────────────────────────
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onBackgroundServiceStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: _kAssistantChannelId,
        initialNotificationTitle: 'Silver-Mate Active',
        initialNotificationContent: 'Monitoring medicine reminders',
        foregroundServiceNotificationId: _kFgNotifId,
        foregroundServiceTypes: [AndroidForegroundType.dataSync],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onBackgroundServiceStart,
      ),
    );
  }

  static Future<void> start() async {
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  static Future<void> stop() async {
    FlutterBackgroundService().invoke('stopService');
  }

  static Future<bool> isRunning() async {
    return await FlutterBackgroundService().isRunning();
  }

  // ✅ THIS WAS MISSING
  static Future<void> saveContext({
    required int elderId,
    required String elderLang,
    required String baseUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sm_eid', elderId);
    await prefs.setString('sm_elang', elderLang);
    await prefs.setString('sm_base_url', baseUrl);
  }
}