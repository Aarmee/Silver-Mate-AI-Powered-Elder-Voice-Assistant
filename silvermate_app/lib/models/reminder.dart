// lib/models/reminder.dart

class Reminder {
  final int id;
  final int elderId;
  final String medicineName;
  final String reminderTime;
  final String daysOfWeek;
  final bool isRecurring;
  final String? ttsMessage;
  final bool isActive;
  final String createdAt;

  Reminder({
    required this.id,
    required this.elderId,
    required this.medicineName,
    required this.reminderTime,
    required this.daysOfWeek,
    required this.isRecurring,
    this.ttsMessage,
    required this.isActive,
    required this.createdAt,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id:           json['id'],
      elderId:      json['elder_id'],
      medicineName: json['medicine_name'],
      reminderTime: json['reminder_time'],
      daysOfWeek:   json['days_of_week'] ?? '1,2,3,4,5,6,7',
      isRecurring:  json['is_recurring'] ?? true,
      ttsMessage:   json['tts_message'],
      isActive:     json['is_active'] ?? true,
      createdAt:    json['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id':            id,
    'elder_id':      elderId,
    'medicine_name': medicineName,
    'reminder_time': reminderTime,
    'days_of_week':  daysOfWeek,
    'is_recurring':  isRecurring,
    'tts_message':   ttsMessage,
    'is_active':     isActive,
    'created_at':    createdAt,
  };

  // Get formatted time string (08:00:00 → 8:00 AM)
  String get formattedTime {
    final parts = reminderTime.split(':');
    if (parts.length < 2) return reminderTime;
    int hour = int.tryParse(parts[0]) ?? 0;
    int minute = int.tryParse(parts[1]) ?? 0;
    String period = hour >= 12 ? 'PM' : 'AM';
    if (hour > 12) hour -= 12;
    if (hour == 0) hour = 12;
    return '$hour:${minute.toString().padLeft(2, '0')} $period';
  }

  // Get TTS message or default
  String get speakMessage =>
    ttsMessage?.isNotEmpty == true
      ? ttsMessage!
      : 'It is time to take your $medicineName. Please take your medicine now.';
}