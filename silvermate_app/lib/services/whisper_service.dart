import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/app_config.dart';

class WhisperService {
  static const String _baseUrl = AppConfig.baseUrl;
  
  /// Transcribe audio using Whisper API (better for Indian accents)
  static Future<String> transcribeAudio({
    required Uint8List audioBytes,
    required String language,
    required int elderId,
  }) async {
    try {
      print('🎤 Sending audio to Whisper API (${audioBytes.length} bytes, lang: $language)');
      
      final uri = Uri.parse('$_baseUrl/api/speech/transcribe');
      final request = http.MultipartRequest('POST', uri);
      
      // Add audio file
      request.files.add(http.MultipartFile.fromBytes(
        'audio',
        audioBytes,
        filename: 'audio.wav',
      ));
      
      // Add form fields
      request.fields['language'] = language;
      request.fields['elder_id'] = elderId.toString();
      
      // Send request
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      
      if (response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        final text = data['text'] ?? '';
        final detectedLang = data['language'] ?? language;
        
        print('✅ Whisper transcription: "$text" (detected: $detectedLang)');
        return text;
      } else {
        print('❌ Whisper API error: ${response.statusCode} - $responseBody');
        return '';
      }
    } catch (e) {
      print('❌ Whisper transcription failed: $e');
      return '';
    }
  }
  
  /// Detect language from audio
  static Future<String> detectLanguage({
    required Uint8List audioBytes,
    required int elderId,
  }) async {
    try {
      print('🌍 Detecting language from audio...');
      
      final uri = Uri.parse('$_baseUrl/api/speech/detect-language');
      final request = http.MultipartRequest('POST', uri);
      
      request.files.add(http.MultipartFile.fromBytes(
        'audio',
        audioBytes,
        filename: 'audio.wav',
      ));
      
      request.fields['elder_id'] = elderId.toString();
      
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      
      if (response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        final language = data['language'] ?? 'en';
        
        print('✅ Language detected: $language');
        return language;
      } else {
        print('❌ Language detection error: ${response.statusCode}');
        return 'en';
      }
    } catch (e) {
      print('❌ Language detection failed: $e');
      return 'en';
    }
  }
  
  /// Get supported languages
  static Future<List<Map<String, String>>> getSupportedLanguages() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/api/speech/supported-languages'),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final languages = data['languages'] as List;
        
        return languages.map((lang) => {
          'code': lang['code'].toString(),
          'name': lang['name'].toString(),
          'native': lang['native'].toString(),
        }).toList();
      }
    } catch (e) {
      print('❌ Failed to get supported languages: $e');
    }
    
    // Fallback list
    return [
      {'code': 'hi', 'name': 'Hindi', 'native': 'हिंदी'},
      {'code': 'en', 'name': 'English', 'native': 'English'},
      {'code': 'ta', 'name': 'Tamil', 'native': 'தமிழ்'},
      {'code': 'te', 'name': 'Telugu', 'native': 'తెలుగు'},
      {'code': 'mr', 'name': 'Marathi', 'native': 'मराठी'},
      {'code': 'gu', 'name': 'Gujarati', 'native': 'ગુજરાતી'},
      {'code': 'bn', 'name': 'Bengali', 'native': 'বাংলা'},
      {'code': 'auto', 'name': 'Auto-detect', 'native': 'Auto'},
    ];
  }
}