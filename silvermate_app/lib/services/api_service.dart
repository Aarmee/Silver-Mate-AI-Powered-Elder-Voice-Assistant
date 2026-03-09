import 'dart:convert';
import 'dart:async';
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
    try {
      print('📤 POST Request to: $_b$path');
      print('   Body: ${jsonEncode(body).substring(0, jsonEncode(body).length > 100 ? 100 : jsonEncode(body).length)}...');
      
      final res = await http.post(Uri.parse('$_b$path'),
          headers: _h(token: token), body: jsonEncode(body))
          .timeout(const Duration(seconds: 30));  // Increased from 12 to 30
      
      print('📥 Response status: ${res.statusCode}');
      
      // Check if response is valid JSON
      dynamic data;
      try {
        data = jsonDecode(res.body);
      } catch (e) {
        print('❌ Invalid JSON response: ${res.body.substring(0, res.body.length > 200 ? 200 : res.body.length)}');
        throw Exception('Invalid server response. Please try again.');
      }
      
      if (res.statusCode >= 400) {
        final errorMsg = data is Map ? (data['detail'] ?? 'Request failed') : 'Request failed';
        print('❌ Server error: $errorMsg');
        throw Exception(errorMsg);
      }
      
      print('✅ Request successful');
      return data is Map<String, dynamic> ? data : {'data': data};
    } on TimeoutException {
      print('❌ Timeout after 30 seconds');
      throw Exception('Connection timeout. Please check your internet.');
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');
      throw Exception('Network error. Please check your connection.');
    } catch (e) {
      print('❌ Unexpected error: $e');
      if (e is Exception) rethrow;
      throw Exception('Unexpected error: $e');
    }
  }

  static Future<dynamic> _get(String path, {String? token}) async {
    try {
      final res = await http.get(Uri.parse('$_b$path'), headers: _h(token: token))
          .timeout(const Duration(seconds: 12));
      
      // Check if response is valid JSON
      dynamic data;
      try {
        data = jsonDecode(res.body);
      } catch (e) {
        throw Exception('Invalid server response. Please try again.');
      }
      
      if (res.statusCode >= 400) {
        final errorMsg = data is Map ? (data['detail'] ?? 'Request failed') : 'Request failed';
        throw Exception(errorMsg);
      }
      
      return data;
    } on TimeoutException {
      throw Exception('Connection timeout. Please check your internet.');
    } on http.ClientException {
      throw Exception('Network error. Please check your connection.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Unexpected error: $e');
    }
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

  static Future<void> logTaken({required int elderId, required int reminderId}) =>
      logAdherence(elderId, reminderId, 'taken');

  static Future<void> logMissed({required int elderId, required int reminderId}) =>
      logAdherence(elderId, reminderId, 'missed');

  static Future<Map<String, dynamic>> adherenceStats(String token, int elderId) async =>
      await _get('/api/adherence/stats/$elderId', token: token);

  // ── Journal ───────────────────────────────────────────────────────────────
  static Future<JournalEntry> saveJournal(int elderId, String text, {String language = 'en'}) async {
    final data = await _post('/api/journal/entry', {
      'elder_id': elderId,
      'raw_text': text,
      'language': language,  // Send elder's language
    });
    return JournalEntry.fromJson(data);
  }
  // ── Reminder Call Conversation (Groq AI) ─────────────────────────────────
  // Called by reminder_call_screen.dart after STT captures elder's response
  static Future<Map<String, dynamic>> reminderChat({
    required int    elderId,
    required String medicineName,
    required String elderResponse,
    required String language,
    required int    turn,
  }) async {
    final data = await _post('/api/journal/reminder-chat', {
      'elder_id':       elderId,
      'medicine_name':  medicineName,
      'elder_response': elderResponse,
      'language':       language,
      'turn':           turn,
    });
    return data;
  }

  // ── Interactive Journal Chat (Gemini multi-turn) ──────────────────────────
  // Called by journal_screen.dart for ongoing conversation
  static Future<Map<String, dynamic>> journalChat({
    required int          elderId,
    required String       message,
    required String       language,
    required List<Map<String, String>> conversationHistory,
  }) async {
    final data = await _post('/api/journal/chat', {
      'elder_id':             elderId,
      'message':              message,
      'language':             language,
      'conversation_history': conversationHistory,
    });
    return data;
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