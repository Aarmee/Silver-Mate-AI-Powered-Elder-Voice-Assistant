import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reminder.dart';
import '../models/elder.dart';

/// ReminderAlarmService
/// ─────────────────────
/// Stores reminder schedules in SharedPreferences.
/// BackgroundService reads these every minute and fires when time matches.
class ReminderAlarmService {
  static final _notif = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true),
    );
    await _notif.initialize(settings);

    // Create alarm channel
    await _notif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'sm_alarm', 'Medicine Alarms',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );

    _initialized = true;
    debugPrint('✅ ReminderAlarmService initialized');
  }

  /// Store all reminders in SharedPreferences for BackgroundService to read.
  /// Clears old ones first so stale reminders don't linger.
  static Future<void> scheduleAll(Elder elder, List<Reminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();

    // Clear old reminder keys for this elder
    final oldKeys = prefs.getKeys()
        .where((k) => k.startsWith('sm_reminder_'))
        .toList();
    for (final k in oldKeys) await prefs.remove(k);

    int count = 0;
    for (final r in reminders) {
      if (!r.isActive) continue;

      final parts = r.reminderTime.split(':');
      if (parts.length < 2) continue;
      final hour   = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;

      final data = {
        'reminder_id':    r.id,
        'elder_id':       elder.id,
        'elder_name':     elder.name,
        'elder_language': elder.language,
        'caregiver_id':   elder.caregiverId ?? 0,
        'medicine_name':  r.medicineName,
        'reminder_time':  r.reminderTime,
        'fire_hour':      hour,
        'fire_minute':    minute,
        'days':           r.daysOfWeek,   // e.g. "1,2,3,4,5,6,7"
      };

      final key = 'sm_reminder_${r.id}';
      await prefs.setString(key, jsonEncode(data));
      count++;
      debugPrint('📅 Stored reminder: ${r.medicineName} at $hour:$minute');
    }

    debugPrint('✅ Stored $count reminders for ${elder.name}');
  }

  /// Cancel all notifications (call on logout)
  static Future<void> cancelAll() async {
    await _notif.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    final keys  = prefs.getKeys()
        .where((k) => k.startsWith('sm_reminder_') || k.startsWith('sm_fired_'))
        .toList();
    for (final k in keys) await prefs.remove(k);
    debugPrint('🗑️ All reminders cancelled');
  }

  static Future<void> cancel(int reminderId) async {
    await _notif.cancel(reminderId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sm_reminder_$reminderId');
    await prefs.remove('sm_fired_$reminderId');
  }
}
