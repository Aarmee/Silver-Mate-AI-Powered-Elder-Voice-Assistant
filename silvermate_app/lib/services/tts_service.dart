// lib/services/tts_service.dart
//
// FIX: Timeout was capped at 10s but speech at 0.45 rate takes much longer.
// Now: timeout = actual text duration at 0.45 rate + 3s buffer, max 60s.
// speak() truly awaits completion before returning.

import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async';

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;
  static Completer<void>? _completer;

  static Future<void> _init() async {
    if (_initialized) return;
    try {
      await _tts.setSpeechRate(0.45);   // slow for elderly
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setCompletionHandler(() {
        if (_completer != null && !_completer!.isCompleted) {
          _completer!.complete();
        }
      });

      _tts.setCancelHandler(() {
        if (_completer != null && !_completer!.isCompleted) {
          _completer!.complete();
        }
      });

      _tts.setErrorHandler((msg) {
        print('❌ TTS Error: $msg');
        if (_completer != null && !_completer!.isCompleted) {
          _completer!.complete();
        }
      });

      _initialized = true;
    } catch (e) {
      print('❌ TTS init failed: $e');
    }
  }

  /// Speak [text] and wait until it fully finishes before returning.
  static Future<void> speak(String text, {String? locale}) async {
    try {
      await _init();

      // Stop any ongoing speech first
      await _tts.stop();
      await Future.delayed(const Duration(milliseconds: 150));

      if (locale != null) {
        await _tts.setLanguage(locale);
      }

      print('🔊 TTS Speaking (${text.length} chars): '
            '"${text.substring(0, text.length > 60 ? 60 : text.length)}..."');

      // Fresh completer for this utterance
      _completer = Completer<void>();

      await _tts.speak(text);

      // Timeout = chars ÷ speed
      // At rate 0.45: ~5 chars/sec for English, ~4 chars/sec for Indian scripts
      // Use 4 chars/sec (conservative) + 4s buffer, max 90s
      final estimatedMs = ((text.length / 4.0) * 1000).round() + 4000;
      final timeoutMs   = estimatedMs.clamp(3000, 90000);

      try {
        await _completer!.future.timeout(Duration(milliseconds: timeoutMs));
        print('✅ TTS finished (${text.length} chars, timeout was ${timeoutMs}ms)');
      } on TimeoutException {
        print('⚠️ TTS timeout after ${timeoutMs}ms — moving on');
        if (!_completer!.isCompleted) _completer!.complete();
      }

      // Small buffer after speech ends before caller can start STT
      await Future.delayed(const Duration(milliseconds: 400));

    } catch (e) {
      print('❌ TTS speak error: $e');
      if (_completer != null && !_completer!.isCompleted) {
        _completer!.complete();
      }
    }
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
      if (_completer != null && !_completer!.isCompleted) {
        _completer!.complete();
      }
    } catch (_) {}
  }
}