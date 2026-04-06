import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import '../config/app_config.dart';

/// SarvamSttService — Server-side Speech-to-Text via Sarvam Saarika v2.5
/// ────────────────────────────────────────────────────────────────────────
/// Used when the app sends recorded audio to the backend for transcription.
/// Superior to on-device speech_to_text for:
///   • All 11 Indian languages
///   • Code-mixed speech (Hinglish, Marathenglish, etc.)
///   • Noisy environments (elderly home background noise)
///   • Accurate number/date reading in Indian languages
///
/// The on-device SpeechToText is still used for live listening (real-time).
/// Sarvam is used for the final transcription of completed utterances.
class SarvamSttService {
  static Future<String?> transcribe({
    required Uint8List audioBytes,
    required String    language,   // 'hi', 'mr', 'gu', 'ta', 'te', 'bn', 'en'
    String             filename  = 'audio.wav',
  }) async {
    try {
      final uri     = Uri.parse('${AppConfig.baseUrl}/api/speech/transcribe');
      final request = http.MultipartRequest('POST', uri)
        ..fields['language'] = language
        ..files.add(http.MultipartFile.fromBytes(
          'audio',
          audioBytes,
          filename: filename,
          contentType: MediaType('audio', filename.endsWith('.mp3') ? 'mpeg' : 'wav'),
        ));

      final streamed = await request.send().timeout(const Duration(seconds: 20));
      final body     = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        final data   = jsonDecode(body) as Map<String, dynamic>;
        final result = data['text'] as String? ?? '';
        debugPrint('✅ Sarvam STT ($language): $result');
        return result.isNotEmpty ? result : null;
      } else {
        debugPrint('❌ Sarvam STT ${streamed.statusCode}: $body');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Sarvam STT error: $e');
      return null;
    }
  }
}
