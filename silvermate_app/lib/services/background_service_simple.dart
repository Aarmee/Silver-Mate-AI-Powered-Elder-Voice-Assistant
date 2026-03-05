import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Simplified background service without foreground mode
/// This avoids Android 13+ permission issues
class SimpleReminderService {
  static Timer? _timer;
  static FlutterLocalNotificationsPlugin? _notifPlugin;
  static FlutterTts? _tts;

  static const _kReminderChannelId = 'silvermate_reminders';
  static const _kReminderChannelName = 'Medicine Reminders';

  static Future<void> initialize() async {
    _notifPlugin = FlutterLocalNotificationsPlugin();
    _tts = FlutterTts();

    // Initialize notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _notifPlugin!.initialize(initSettings);

    // Create notification channel
    final android = _notifPlugin!.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          _kReminderChannelId,
          _kReminderChannelName,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }
  }

  static Future<void> start() async {
    if (_timer != null && _timer!.isActive) {
      return; // Already running
    }

    // Check reminders every minute
    _timer = Timer.periodic(const Duration(minutes: 1), (_) async {
      await _checkReminders();
    });

    // Check immediately
    await _checkReminders();
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _checkReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final elderId = prefs.getInt('sm_eid');
      final baseUrl = prefs.getString('sm_base_url') ?? 'http://10.0.2.2:8000';

      if (elderId == null) return;

      final res = await http
          .get(
            Uri.parse('$baseUrl/api/reminders/sync/$elderId'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) return;

      dynamic jsonData;
      try {
        jsonData = jsonDecode(res.body);
      } catch (e) {
        return;
      }

      if (jsonData is! List) return;

      final List reminders = jsonData;
      final now = DateTime.now();
      final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      for (final r in reminders) {
        if (r is! Map) continue;
        if (!(r['is_active'] ?? true)) continue;

        final reminderTimeRaw = r['reminder_time'];
        if (reminderTimeRaw == null || reminderTimeRaw is! String) continue;

        final reminderTime = reminderTimeRaw.length >= 5 
            ? reminderTimeRaw.substring(0, 5) 
            : reminderTimeRaw;

        if (reminderTime == hhmm) {
          final medicineName = r['medicine_name']?.toString() ?? 'your medicine';

          // Show notification
          await _notifPlugin?.show(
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
                playSound: true,
                enableVibration: true,
              ),
            ),
          );

          // Speak reminder
          final lang = prefs.getString('sm_elang') ?? 'en';
          const locales = {
            'hi': 'hi-IN',
            'en': 'en-IN',
            'mr': 'mr-IN',
            'gu': 'gu-IN',
            'ta': 'ta-IN',
            'te': 'te-IN',
          };

          await _tts?.setLanguage(locales[lang] ?? 'en-IN');
          await _tts?.speak('It is time to take your $medicineName.');
        }
      }
    } catch (e) {
      // Silently fail
    }
  }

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
