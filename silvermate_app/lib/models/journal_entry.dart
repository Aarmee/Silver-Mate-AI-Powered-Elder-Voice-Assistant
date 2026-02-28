// lib/models/journal_entry.dart

class JournalEntry {
  final int id;
  final int elderId;
  final String rawText;
  final double? moodScore;
  final String? moodLabel;
  final String? aiSummary;
  final String recordedAt;

  JournalEntry({
    required this.id,
    required this.elderId,
    required this.rawText,
    this.moodScore,
    this.moodLabel,
    this.aiSummary,
    required this.recordedAt,
  });

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id:         json['id'],
      elderId:    json['elder_id'],
      rawText:    json['raw_text'],
      moodScore:  (json['mood_score'] as num?)?.toDouble(),
      moodLabel:  json['mood_label'],
      aiSummary:  json['ai_summary'],
      recordedAt: json['recorded_at'] ?? '',
    );
  }

  String get moodEmoji {
    switch (moodLabel) {
      case 'happy':   return '😊';
      case 'sad':     return '😢';
      case 'anxious': return '😟';
      default:        return '😐';
    }
  }
}