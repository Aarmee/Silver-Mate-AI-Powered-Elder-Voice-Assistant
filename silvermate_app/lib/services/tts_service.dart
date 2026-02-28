import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;

  static Future<void> init({String language = 'en-US'}) async {
    if (_initialized) return;
    await _tts.setLanguage(language);
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _initialized = true;
  }

  static Future<void> speak(String text, {String? locale}) async {
    await init();
    if (locale != null) {
      await _tts.setLanguage(locale);
    }
    await _tts.stop();
    await _tts.speak(text);
  }
}