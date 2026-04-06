// lib/services/alarm_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// Schedules exact medicine alarms via native Android AlarmManager.
// Called from MainShell after elder logs in and reminders are synced.
//
// Architecture:
//   Flutter (alarm_service.dart)
//     → MethodChannel
//       → MainActivity.kt (configureFlutterEngine)
//         → NativeAlarmScheduler.schedule(context, alarmId, payload, epochMs)
//           → AlarmManager.setExactAndAllowWhileIdle()
//             → AlarmReceiver.onReceive() [fires at exact time, even killed]
//               → wakeScreen() + playRingtone() + startActivity(MedicineCallActivity)
//                 → Elder taps Accept
//                   → SharedPrefs: pending_alarm_payload = payload
//                     → MainActivity starts
//                       → Flutter reads payload → MedicineCallScreen
//                         → TTS asks "did you take medicine?"
//                           → YES → logAdherence(taken)
//                           → NO  → logAdherence(missed) + scheduleRetry(10min)

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reminder.dart';
import '../models/elder.dart';

const MethodChannel _ch = MethodChannel('com.example.silvermate_app/alarm');

class AlarmService {

  // ── Initialize (nothing to do — native AlarmManager needs no setup) ────────
  static Future<void> init() async {
    debugPrint('✅ AlarmService ready');
  }

  // ── Request permissions needed for lock-screen alarms ─────────────────────
  // Opens Android settings dialogs — only shows if not already granted
  static Future<void> requestPermissions(BuildContext context) async {
    try {
      await _ch.invokeMethod('requestAlarmPermissions');
    } catch (e) {
      debugPrint('requestAlarmPermissions: $e');
    }
  }

  // ── Schedule all reminders for this elder ─────────────────────────────────
  static Future<void> scheduleAll(Elder elder, List<Reminder> reminders) async {
    int scheduled = 0;

    for (final r in reminders) {
      if (!r.isActive) continue;

      // Parse HH:MM or HH:MM:SS
      final parts  = r.reminderTime.split(':');
      if (parts.length < 2) continue;
      final h      = int.tryParse(parts[0]) ?? 0;
      final m      = int.tryParse(parts[1]) ?? 0;
      final days   = r.daysOfWeek
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
      if (days.isEmpty) continue;

      // Build the payload JSON that AlarmReceiver and MedicineCallScreen will read
      final payload = jsonEncode({
        'reminder_id':    r.id,
        'elder_id':       elder.id,
        'elder_name':     elder.name,
        'elder_language': elder.language,
        'medicine_name':  r.medicineName,
        'reminder_time':  r.reminderTime,
        'fire_hour':      h,
        'fire_minute':    m,
        'days':           r.daysOfWeek,
      });

      // Store in SharedPreferences so BootReceiver can reschedule after reboot
      // Key must start with "flutter." — Flutter SharedPreferences prefix
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sm_alarm_payload_${r.id}', payload);

      // Calculate next fire time
      final fireAt = _nextFireTime(h, m, days);

      // Schedule via native AlarmManager
      try {
        await _ch.invokeMethod('scheduleAlarm', {
          'alarmId':     r.id,
          'payload':     payload,
          'fireEpochMs': fireAt.millisecondsSinceEpoch,
        });
        scheduled++;
        debugPrint('📅 Alarm set: ${r.medicineName} → $fireAt (id=${r.id})');
      } catch (e) {
        debugPrint('❌ scheduleAlarm failed for ${r.medicineName}: $e');
      }
    }

    debugPrint('✅ Scheduled $scheduled alarms for ${elder.name}');
  }

  // ── Schedule a retry alarm N minutes from now ─────────────────────────────
  // Called from MedicineCallScreen when elder says "not yet"
  static Future<void> scheduleRetry({
    required int    reminderId,
    required String medicineName,
    required String elderName,
    required String elderLanguage,
    required int    elderId,
    int             delayMinutes = 10,
  }) async {
    // Re-use stored payload if available, otherwise build a minimal one
    final prefs         = await SharedPreferences.getInstance();
    final storedPayload = prefs.getString('sm_alarm_payload_$reminderId');

    final payload = storedPayload ?? jsonEncode({
      'reminder_id':    reminderId,
      'elder_id':       elderId,
      'elder_name':     elderName,
      'elder_language': elderLanguage,
      'medicine_name':  medicineName,
      'reminder_time':  '',
      'fire_hour':      0,
      'fire_minute':    0,
      'days':           '1,2,3,4,5,6,7',
    });

    final fireAt  = DateTime.now().add(Duration(minutes: delayMinutes));
    // Use a different ID (reminderId + 10000) so it doesn't clash with daily alarm
    final retryId = reminderId + 10000;

    try {
      await _ch.invokeMethod('scheduleAlarm', {
        'alarmId':     retryId,
        'payload':     payload,
        'fireEpochMs': fireAt.millisecondsSinceEpoch,
      });
      debugPrint('⏰ Retry alarm: $medicineName in $delayMinutes min at $fireAt');
    } catch (e) {
      debugPrint('❌ scheduleRetry failed: $e');
    }
  }

  // ── Stop native ringtone ───────────────────────────────────────────────────
  static Future<void> stopRingtone() async {
    try { await _ch.invokeMethod('stopRingtone'); } catch (_) {}
  }

  // ── Read pending alarm payload stored by MedicineCallActivity ─────────────
  // Returns null if no pending alarm
  static Future<String?> getPendingPayload() async {
    try {
      final result = await _ch.invokeMethod<String?>('getPendingAlarmPayload');
      return result;
    } catch (e) {
      debugPrint('getPendingPayload: $e');
      return null;
    }
  }

  // ── Cancel a specific alarm ────────────────────────────────────────────────
  static Future<void> cancel(int reminderId) async {
    try {
      await _ch.invokeMethod('cancelAlarm', {'alarmId': reminderId});
      await _ch.invokeMethod('cancelAlarm', {'alarmId': reminderId + 10000});
    } catch (e) {
      debugPrint('cancelAlarm: $e');
    }
  }

  // ── Calculate next fire DateTime ───────────────────────────────────────────
  // Handles: time already passed today → tomorrow
  //          weekday restrictions → next valid day
  static DateTime _nextFireTime(int hour, int minute, List<int> days) {
    final now  = DateTime.now();
    var   fire = DateTime(now.year, now.month, now.day, hour, minute, 0);

    // If time has already passed today (>60s ago), start from tomorrow
    if (fire.isBefore(now.subtract(const Duration(seconds: 60)))) {
      fire = fire.add(const Duration(days: 1));
    }

    // Advance to next valid weekday (1=Mon, 7=Sun)
    int tries = 0;
    while (!days.contains(fire.weekday) && tries++ < 8) {
      fire = fire.add(const Duration(days: 1));
    }

    return fire;
  }
}
