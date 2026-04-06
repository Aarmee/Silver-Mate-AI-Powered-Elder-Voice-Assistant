class Reminder {
  final int     id;
  final int     elderId;
  final String  medicineName;
  final String  reminderTime;
  final String  daysOfWeek;
  final bool    isRecurring;
  final String? ttsMessage;
  final bool    isActive;

  Reminder({
    required this.id,
    required this.elderId,
    required this.medicineName,
    required this.reminderTime,
    required this.daysOfWeek,
    required this.isRecurring,
    this.ttsMessage,
    required this.isActive,
  });

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id:           j['id'],
    elderId:      j['elder_id'],
    medicineName: j['medicine_name'],
    reminderTime: j['reminder_time'],
    daysOfWeek:   j['days_of_week'] ?? '1,2,3,4,5,6,7',
    isRecurring:  j['is_recurring'] ?? true,
    ttsMessage:   j['tts_message'],
    isActive:     j['is_active'] ?? true,
  );

  String get formattedTime {
    final p = reminderTime.split(':');
    if (p.length < 2) return reminderTime;
    int h = int.tryParse(p[0]) ?? 0;
    int m = int.tryParse(p[1]) ?? 0;
    final period = h >= 12 ? 'PM' : 'AM';
    if (h > 12) h -= 12;
    if (h == 0) h = 12;
    return '$h:${m.toString().padLeft(2, '0')} $period';
  }

  String get speakMessage => (ttsMessage?.isNotEmpty == true)
    ? ttsMessage!
    : 'Time to take your $medicineName. Please take your medicine now.';
}
