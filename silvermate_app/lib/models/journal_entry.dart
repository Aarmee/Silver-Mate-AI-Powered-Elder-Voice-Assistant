class JournalEntry {
  final int     id;
  final int     elderId;
  final String  rawText;
  final double? moodScore;
  final String? moodLabel;
  final String? aiSummary;
  final String  recordedAt;

  JournalEntry({
    required this.id, required this.elderId, required this.rawText,
    this.moodScore, this.moodLabel, this.aiSummary, required this.recordedAt,
  });

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
    id:         j['id'],
    elderId:    j['elder_id'],
    rawText:    j['raw_text'],
    moodScore:  (j['mood_score'] as num?)?.toDouble(),
    moodLabel:  j['mood_label'],
    aiSummary:  j['ai_summary'],
    recordedAt: j['recorded_at'] ?? '',
  );

  String get moodEmoji {
    switch (moodLabel) {
      case 'happy':   return '😊';
      case 'sad':     return '😢';
      case 'anxious': return '😟';
      default:        return '😐';
    }
  }
}
