import 'package:flutter/services.dart';

class CallUIService {
  static const platform = MethodChannel('com.silvermate/reminder_call');
  
  /// Show full-screen call-like UI for reminder
  static Future<void> showReminderCall({
    required String medicineName,
    required String elderName,
    required int elderId,
    required int reminderId,
    required String time,
    required String elderLanguage,
  }) async {
    try {
      print('📞 Launching call UI for: $medicineName');
      await platform.invokeMethod('showReminderCall', {
        'medicine_name': medicineName,
        'elder_name': elderName,
        'elder_id': elderId,
        'reminder_id': reminderId,
        'time': time,
        'elder_language': elderLanguage,
      });
      print('✅ Call UI launched successfully');
    } catch (e) {
      print('❌ Failed to show reminder call: $e');
    }
  }
}
