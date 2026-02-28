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
        .timeout(const Duration(seconds: 12));
    final data = jsonDecode(res.body);
    if (res.statusCode >= 400) throw Exception(data['detail'] ?? 'Request failed');
    return data;
  }

  static Future<dynamic> _get(String path, {String? token}) async {
    final res = await http.get(Uri.parse('$_b$path'), headers: _h(token: token))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode >= 400) {
      final d = jsonDecode(res.body);
      throw Exception(d['detail'] ?? 'Request failed');
    }
    return jsonDecode(res.body);
  }

  // ── Auth ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> register(String email, String password, String name) =>
      _post('/api/auth/register', {'email': email, 'password': password, 'name': name});

  static Future<Map<String, dynamic>> login(String email, String password) =>
      _post('/api/auth/login', {'email': email, 'password': password});

  // ── Elders ────────────────────────────────────────────────────────────────
  static Future<List<Elder>> getElders(String token) async {
    final data = await _get('/api/elders/', token: token) as List;
    return data.map((e) => Elder.fromJson(e)).toList();
  }

  static Future<Elder> createElder(
      String token, String name, int? age, String? phone, String lang) async {
    final data = await _post('/api/elders/',
        {'name': name, 'age': age, 'phone_number': phone, 'language': lang},
        token: token);
    return Elder.fromJson(data);
  }

  // ── Reminders ─────────────────────────────────────────────────────────────
  static Future<List<Reminder>> syncReminders(int elderId) async {
    final data = await _get('/api/reminders/sync/$elderId') as List;
    return data.map((r) => Reminder.fromJson(r)).toList();
  }

  // ── Adherence ─────────────────────────────────────────────────────────────
  static Future<void> logAdherence(int elderId, int? reminderId, String status) =>
      _post('/api/adherence/log', {
        'elder_id': elderId,
        'reminder_id': reminderId,
        'status': status,
        'response_method': 'button',
      });

  static Future<Map<String, dynamic>> adherenceStats(String token, int elderId) async =>
      await _get('/api/adherence/stats/$elderId', token: token);

  // ── Journal ───────────────────────────────────────────────────────────────
  static Future<JournalEntry> saveJournal(int elderId, String text) async {
    final data = await _post('/api/journal/entry', {'elder_id': elderId, 'raw_text': text});
    return JournalEntry.fromJson(data);
  }

  static Future<Map<String, dynamic>> moodSummary(String token, int elderId) async =>
      await _get('/api/journal/summary/$elderId', token: token);

  static Future<String> detectIntent(String text) async {
    try {
      final data = await _post('/api/journal/intent', {'text': text});
      return data['intent'] ?? 'JOURNAL';
    } catch (_) {
      return 'JOURNAL';
    }
  }

  // ── Reports ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> generateReport(String token, int elderId) async =>
      await _post('/api/reports/generate/$elderId', {}, token: token);

  static Future<Map<String, dynamic>> latestReport(String token, int elderId) async =>
      await _get('/api/reports/weekly/$elderId', token: token);
}