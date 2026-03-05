class Elder {
  final int id;
  final String name;
  final int? age;
  final String? phoneNumber;
  final String language;
  final bool isActive;

  Elder({
    required this.id,
    required this.name,
    this.age,
    this.phoneNumber,
    required this.language,
    required this.isActive,
  });

  factory Elder.fromJson(Map<String, dynamic> json) {
    return Elder(
      id:          json['id'],
      name:        json['name'],
      age:         json['age'],
      phoneNumber: json['phone_number'],
      language:    json['language'] ?? 'en',
      isActive:    json['is_active'] ?? true,
    );
  }

  // ── TTS locale for flutter_tts ────────────────────────────────────────────
  String get ttsLocale {
    const map = {
      'hi': 'hi-IN',
      'en': 'en-IN',
      'mr': 'mr-IN',
      'gu': 'gu-IN',
      'ta': 'ta-IN',
      'te': 'te-IN',
      'bn': 'bn-IN',
    };
    return map[language] ?? 'en-IN';
  }
}