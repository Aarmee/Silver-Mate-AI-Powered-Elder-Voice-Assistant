import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/reminder.dart';
import '../models/elder.dart';
import '../models/journal_entry.dart';

class ApiService {
  static const _b = AppConfig.baseUrl;

  static Map<String, String> _h({String? token}) {
    final h = {'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (token != null) h['Authorization'] = 'Bearer $token';
    return h;
  }

  static Future<Map<String, dynamic>> _post(String path, Map body, {String? token}) async {
    final res = await http.post(Uri.parse('$_b$path'),
        headers: _h(token: token), body: jsonEncode(body))
        .timeout(const Duration(seconds: 30));
    final data = jsonDecode(res.body);
    if (res.statusCode >= 400) throw Exception(data['detail'] ?? 'Request failed');
    return data;
  }

  static Future<dynamic> _get(String path, {String? token}) async {
    final res = await http.get(Uri.parse('$_b$path'), headers: _h(token: token))
        .timeout(const Duration(seconds: 30));
    if (res.statusCode >= 400) {
      final d = jsonDecode(res.body);
      throw Exception(d['detail'] ?? 'Request failed');
    }
    return jsonDecode(res.body);
  }

  // Elder Login
  static Future<Map<String, dynamic>> elderLogin(String username, String password) =>
      _post('/api/auth/elder-login', {'username': username, 'password': password});

  // Reminders
  static Future<List<Reminder>> syncReminders(int elderId) async {
    final data = await _get('/api/reminders/sync/$elderId') as List;
    return data.map((r) => Reminder.fromJson(r)).toList();
  }

  // Adherence
  static Future<void> logAdherence(int elderId, int? reminderId, String status) =>
      _post('/api/adherence/log', {
        'elder_id': elderId, 'reminder_id': reminderId,
        'status': status, 'response_method': 'button'});

  static Future<void> logTaken({required int elderId, required int reminderId}) =>
      logAdherence(elderId, reminderId, 'taken');

  static Future<void> logMissed({required int elderId, required int reminderId}) =>
      logAdherence(elderId, reminderId, 'missed');

  static Future<Map<String, dynamic>> adherenceStats(String token, int elderId) async =>
      await _get('/api/adherence/stats/$elderId', token: token);

  static Future<Map<String, dynamic>> getStreak(String token, int elderId) async =>
      await _get('/api/adherence/streak/$elderId', token: token);

  static Future<Map<String, dynamic>> sendSos(int elderId,
      {double? lat, double? lng}) async =>
      _post('/api/adherence/sos/$elderId',
          lat != null ? {'latitude': lat, 'longitude': lng} : {});

  // Journal
  static Future<JournalEntry> saveJournal(int elderId, String text, String language) async {
    final data = await _post('/api/journal/entry',
        {'elder_id': elderId, 'raw_text': text, 'language': language});
    return JournalEntry.fromJson(data);
  }

  static Future<Map<String, dynamic>> conversationTurn({
    required int elderId, required String text,
    required String language, List<Map<String, String>> context = const [],
  }) async =>
      _post('/api/journal/conversation', {
        'elder_id': elderId, 'text': text,
        'language': language, 'context': context});

  // Called when elder closes journal — summarizes the full session
  static Future<void> summarizeJournalSession({
    required int elderId,
    required List<String> messages,
    required String language,
    String elderName = '',
  }) async {
    if (messages.isEmpty) return;
    await _post('/api/journal/summarize-session', {
      'elder_id':   elderId,
      'messages':   messages,
      'language':   language,
      'elder_name': elderName,
    });
  }

  static Future<Map<String, dynamic>> moodSummary(String token, int elderId) async =>
      await _get('/api/journal/summary/$elderId', token: token);

  // Elders
  static Future<List<Elder>> getElders(String token) async {
    final data = await _get('/api/elders/', token: token) as List;
    return data.map((e) => Elder.fromJson(e)).toList();
  }
}
