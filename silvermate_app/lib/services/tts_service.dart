import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;

  static Future<void> init({String language = 'en-US'}) async {
    if (_initialized) return;
    try {
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _initialized = true;
      print('✅ TTS initialized with language: $language');
    } catch (e) {
      print('❌ TTS initialization failed: $e');
    }
  }

  static Future<void> speak(String text, {String? locale}) async {
    try {
      await init();
      if (locale != null) {
        await _tts.setLanguage(locale);
      }
      await _tts.stop();
      
      print('🔊 TTS Speaking: "${text.substring(0, text.length > 50 ? 50 : text.length)}..."');
      await _tts.speak(text);
      
      // Wait a bit to ensure speech starts
      await Future.delayed(const Duration(milliseconds: 500));
      print('✅ TTS speech initiated');
    } catch (e) {
      print('❌ TTS Error: $e');
    }
  }
}