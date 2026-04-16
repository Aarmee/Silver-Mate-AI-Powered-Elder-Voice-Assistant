// lib/services/background_service_simple.dart
//
// Timer-based reminder checker (no foreground service complexity).
// When reminder fires → notification + launches ReminderCallScreen via
// a global navigator key, passing all data as constructor arguments.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/reminder_call_screen.dart';

// ── Global navigator key — assigned from main.dart after app starts ──────────
// main.dart does: silverMateNavigatorKey = navigatorKey;
GlobalKey<NavigatorState> silverMateNavigatorKey = GlobalKey<NavigatorState>();

class SimpleReminderService {
  static Timer? _timer;
  static FlutterLocalNotificationsPlugin? _notifPlugin;
  static FlutterTts? _tts;
  static final Set<String> _fired = {};
  static bool screenOpen = false;  // public — read by main.dart to prevent double-open

  static const _kChannelId   = 'silvermate_reminders';
  static const _kChannelName = 'Medicine Reminders';

  // ── Start ─────────────────────────────────────────────────────────────────
  static Future<void> start() async {
    await _initNotifications();
    await _initTts();

    // Check immediately, then every minute
    await _checkReminders();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _checkReminders());
  }

  static void stop() => _timer?.cancel();

  // ── Notifications ─────────────────────────────────────────────────────────
  static Future<void> _initNotifications() async {
    _notifPlugin = FlutterLocalNotificationsPlugin();
    await _notifPlugin!.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: _onNotifTap,
    );
  }

  static void _onNotifTap(NotificationResponse r) {
    // Notification tap does nothing extra — call screen already shown
  }

  // ── TTS ───────────────────────────────────────────────────────────────────
  static Future<void> _initTts() async {
    _tts = FlutterTts();
    await _tts!.setSpeechRate(0.45);
    await _tts!.setVolume(1.0);
  }

  // ── Check reminders ───────────────────────────────────────────────────────
  static Future<void> _checkReminders() async {
    try {
      final prefs      = await SharedPreferences.getInstance();
      final elderId    = prefs.getInt('sm_eid');
      final elderLang  = prefs.getString('sm_elang') ?? 'en';
      final elderName  = prefs.getString('sm_ename') ?? '';
      final baseUrl    = prefs.getString('sm_base_url') ?? '';

      if (elderId == null || baseUrl.isEmpty) return;

      final now  = DateTime.now();
      final hhmm = '${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';

      final resp = await http
          .get(Uri.parse('$baseUrl/api/reminders/sync/$elderId'))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return;

      final reminders = jsonDecode(resp.body) as List;

      for (final r in reminders) {
        final raw  = r['reminder_time']?.toString() ?? '';
        final time = raw.length >= 5 ? raw.substring(0, 5) : raw;
        if (time != hhmm) continue;

        final fireKey = '$elderId-${r['id']}-$hhmm';
        if (_fired.contains(fireKey)) continue;
        if (screenOpen) continue;  // native alarm already showing UI
        _fired.add(fireKey);
        screenOpen = true;
        Future.delayed(const Duration(minutes: 2), () {
          _fired.remove(fireKey);
          screenOpen = false;
        });

        final medicine    = r['medicine_name']?.toString() ?? 'your medicine';
        final reminderId  = r['id'] as int? ?? 0;

        // 1. Show notification
        await _notifPlugin?.show(
          reminderId,
          '💊 Medicine Time!',
          'Time to take $medicine',
          NotificationDetails(
            android: AndroidNotificationDetails(
              _kChannelId, _kChannelName,
              importance:      Importance.max,
              priority:        Priority.high,
              icon:            '@mipmap/ic_launcher',
              playSound:       true,
              enableVibration: true,
              fullScreenIntent: true,
            ),
          ),
        );

        // 2. Navigate to call screen with all data as constructor args
        final nav = silverMateNavigatorKey.currentState;
        final route = MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ReminderCallScreen(
            medicineName: medicine,
            elderName:    elderName,
            elderId:      elderId,
            reminderId:   reminderId,
            time:         hhmm,
            lang:         elderLang,
          ),
        );

        if (nav == null) {
          debugPrint('⚠️ Navigator not ready, retrying in 2s...');
          await Future.delayed(const Duration(seconds: 2));
          silverMateNavigatorKey.currentState?.push(route)
              .then((_) => screenOpen = false);
        } else {
          nav.push(route).then((_) => screenOpen = false);
        }
      }
    } catch (_) {
      // Never crash the timer loop
    }
  }

  // ── Save context (call from HomeScreen after elder loads) ─────────────────
  static Future<void> saveContext({
    required int    elderId,
    required String elderName,
    required String elderLang,
    required String baseUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sm_eid',        elderId);
    await prefs.setString('sm_ename',   elderName);
    await prefs.setString('sm_elang',   elderLang);
    await prefs.setString('sm_base_url', baseUrl);
    debugPrint('✅ Reminder context saved: elder=$elderName ($elderLang) id=$elderId');
  }
}