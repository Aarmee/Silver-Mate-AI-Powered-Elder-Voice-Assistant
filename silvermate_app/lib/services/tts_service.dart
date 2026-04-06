import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// TtsService — Silver-Mate Voice Output
/// ─────────────────────────────────────
/// Exposes onStart/onComplete so screens can track TTS state
/// and prevent mic from starting while TTS is still playing.
class TtsService {
  static final FlutterTts _tts          = FlutterTts();
  static bool             _initialized  = false;
  static bool             _speaking     = false;
  static String?          _currentLocale;
  static List<String>     _available    = [];

  /// Optional external callbacks — set by JournalScreen
  static VoidCallback? onStart;
  static VoidCallback? onComplete;

  static Future<void> _ensureInit() async {
    if (_initialized) return;

    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() {
      _speaking = true;
      onStart?.call();
    });
    _tts.setCompletionHandler(() {
      _speaking = false;
      onComplete?.call();
    });
    _tts.setErrorHandler((_) {
      _speaking = false;
      onComplete?.call();
    });
    _tts.setCancelHandler(() {
      _speaking = false;
      onComplete?.call();
    });

    // Get available languages
    try {
      final langs = await _tts.getLanguages as List?;
      if (langs != null) {
        _available = langs.map((e) => e.toString().toLowerCase()).toList();
        debugPrint('✅ TTS languages: ${_available.take(8).toList()}');
      }
    } catch (e) {
      debugPrint('⚠️ TTS language list error: $e');
    }

    _initialized = true;
  }

  static Future<String> _resolveLocale(String preferred) async {
    await _ensureInit();
    if (_available.isEmpty) return preferred;
    final p = preferred.toLowerCase();
    if (_available.contains(p)) return preferred;
    final prefix = p.split('-')[0];
    final match  = _available.firstWhere((l) => l.startsWith(prefix), orElse: () => '');
    if (match.isNotEmpty) return match;
    if (_available.contains('en-in')) return 'en-IN';
    return preferred;
  }

  static Future<void> speak(String text, {String locale = 'hi-IN'}) async {
    if (text.trim().isEmpty) return;
    await _ensureInit();
    final resolved = await _resolveLocale(locale);
    if (resolved != _currentLocale) {
      await _tts.setLanguage(resolved);
      _currentLocale = resolved;
      debugPrint('🗣 TTS locale → $resolved');
    }
    await _tts.stop();
    _speaking = false;
    await _tts.speak(text);
    debugPrint('🔊 TTS ($resolved): ${text.substring(0, text.length.clamp(0, 60))}');
  }

  static Future<void> stop() async {
    await _tts.stop();
    _speaking = false;
  }

  /// Waits for TTS to fully finish.
  /// Uses the _speaking flag updated by completion handler.
  static Future<void> waitUntilDone() async {
    await Future.delayed(const Duration(milliseconds: 300));
    int guard = 0;
    while (_speaking && guard < 300) {
      await Future.delayed(const Duration(milliseconds: 100));
      guard++;
    }
    // Extra silence buffer so mic doesn't pick up TTS echo
    await Future.delayed(const Duration(milliseconds: 400));
  }
}
