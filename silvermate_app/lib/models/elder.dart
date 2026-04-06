class Elder {
  final int     id;
  final String  name;
  final int?    age;
  final String? phoneNumber;
  final String  language;
  final bool    isActive;
  final int?    caregiverId;

  Elder({required this.id, required this.name, this.age,
    this.phoneNumber, required this.language,
    required this.isActive, this.caregiverId});

  factory Elder.fromJson(Map<String, dynamic> j) => Elder(
    id: j['id'], name: j['name'], age: j['age'],
    phoneNumber: j['phone_number'], language: j['language'] ?? 'hi',
    isActive: j['is_active'] ?? true, caregiverId: j['caregiver_id']);

  String get ttsLocale => const {
    'hi':'hi-IN','en':'en-IN','mr':'mr-IN',
    'gu':'gu-IN','ta':'ta-IN','te':'te-IN','bn':'bn-IN',
  }[language] ?? 'hi-IN';

  String get sttLocale => const {
    'hi':'hi_IN','en':'en_IN','mr':'mr_IN',
    'gu':'gu_IN','ta':'ta_IN','te':'te_IN','bn':'bn_IN',
  }[language] ?? 'hi_IN';

  String get languageName => const {
    'hi':'हिंदी','en':'English','mr':'मराठी',
    'gu':'ગુજરાતી','ta':'தமிழ்','te':'తెలుగు','bn':'বাংলা',
  }[language] ?? language.toUpperCase();
}
