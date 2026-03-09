import 'dart:async';
import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  static final SpeechToText _stt = SpeechToText();
  static bool _sttInitialized = false;
  
  /// Initialize speech recognition with better error handling
  static Future<bool> initialize() async {
    try {
      print('🎤 Initializing speech recognition...');
      
      // Stop any existing session first
      try {
        await _stt.stop();
      } catch (e) {
        // Ignore stop errors during initialization
      }
      
      _sttInitialized = await _stt.initialize(
        onError: (error) {
          print('⚠️ STT Error: $error');
          // Don't treat "error_no_match" as a fatal error
          if (error.errorMsg == 'error_no_match') {
            print('ℹ️ No speech detected (this is normal)');
          }
        },
        onStatus: (status) => print('🎤 STT Status: $status'),
      );
      
      if (_sttInitialized) {
        // Test if microphone is available
        final isAvailable = _stt.isAvailable;
        final isListening = _stt.isListening;
        print('✅ Speech service initialized successfully');
        print('📱 STT Available: $isAvailable, Currently listening: $isListening');
        
        // Check if we have microphone permission
        try {
          final locales = await _stt.locales();
          print('📍 Found ${locales.length} available locales');
          
          // Log some key locales for debugging
          final keyLocales = locales.where((l) => 
            l.localeId.contains('en_') || 
            l.localeId.contains('hi_') || 
            l.localeId.contains('gu_') ||
            l.localeId.contains('ta_') ||
            l.localeId.contains('te_')
          ).map((l) => l.localeId).toList();
          print('🔑 Key locales available: $keyLocales');
          
        } catch (e) {
          print('⚠️ Could not get locales: $e');
        }
      } else {
        print('❌ Speech recognition not available on this device');
      }
      
      return _sttInitialized;
    } catch (e) {
      print('❌ Speech service initialization failed: $e');
      return false;
    }
  }
  
  /// Listen for speech with improved settings for Indian accents
  static Future<String> listen({
    required String language,
    required int elderId,
    Duration timeout = const Duration(seconds: 15),
    Function(String)? onPartialResult,
  }) async {
    if (!_sttInitialized) {
      print('❌ STT not initialized, trying to initialize...');
      final initialized = await initialize();
      if (!initialized) {
        print('❌ Could not initialize STT');
        return '';
      }
    }
    
    String result = '';
    bool completed = false;
    final completer = Completer<String>();
    
    try {
      final localeId = _getOptimalLocale(language);
      print('🎤 Starting STT with optimized settings (locale: $localeId, language: $language)');
      print('⏳ Will listen for up to ${timeout.inSeconds} seconds...');
      
      // Try multiple approaches to get STT working
      bool? success;
      
      // Approach 1: Try with the specified locale
      try {
        print('🔄 Attempt 1: Using locale $localeId');
        success = await _stt.listen(
          onResult: (speechResult) {
            try {
              result = speechResult.recognizedWords.trim();
              onPartialResult?.call(result);
              
              print('🎤 Heard: "$result" (final: ${speechResult.finalResult}, confidence: ${speechResult.confidence ?? 0.0})');
              
              // Accept final results immediately
              if (speechResult.finalResult && result.isNotEmpty) {
                completed = true;
                if (!completer.isCompleted) {
                  print('✅ Got final result, completing...');
                  completer.complete(result);
                }
              }
              // Also accept confident partial results after some time
              else if (speechResult.hasConfidenceRating && 
                      (speechResult.confidence ?? 0.0) > 0.4 && 
                      result.isNotEmpty) {
                // Wait a bit to see if we get a final result
                Future.delayed(const Duration(seconds: 4), () {
                  if (!completed && !completer.isCompleted) {
                    print('🎤 Using confident partial result: "$result"');
                    completed = true;
                    completer.complete(result);
                  }
                });
              }
            } catch (e) {
              print('⚠️ Error in onResult callback: $e');
            }
          },
          listenFor: timeout,
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          localeId: localeId,
          cancelOnError: false,
          listenMode: ListenMode.confirmation,
          sampleRate: 16000,
        );
      } catch (e) {
        print('❌ Approach 1 failed: $e');
        success = null;
      }
      
      // Approach 2: If first approach failed, try with default English
      if (success != true && localeId != 'en_IN') {
        try {
          print('🔄 Approach 2: Fallback to en_IN');
          await _stt.stop(); // Stop any previous attempt
          await Future.delayed(const Duration(milliseconds: 500));
          
          success = await _stt.listen(
            onResult: (speechResult) {
              try {
                result = speechResult.recognizedWords.trim();
                onPartialResult?.call(result);
                
                print('🎤 Heard (en_IN): "$result" (final: ${speechResult.finalResult})');
                
                if (speechResult.finalResult && result.isNotEmpty) {
                  completed = true;
                  if (!completer.isCompleted) {
                    completer.complete(result);
                  }
                }
              } catch (e) {
                print('⚠️ Error in fallback onResult: $e');
              }
            },
            listenFor: timeout,
            pauseFor: const Duration(seconds: 3),
            partialResults: true,
            localeId: 'en_IN',
            cancelOnError: false,
            listenMode: ListenMode.confirmation,
          );
        } catch (e) {
          print('❌ Approach 2 failed: $e');
          success = null;
        }
      }
      
      // Approach 3: If still failing, try with basic settings
      if (success != true) {
        try {
          print('🔄 Approach 3: Basic settings with en_US');
          await _stt.stop();
          await Future.delayed(const Duration(milliseconds: 500));
          
          success = await _stt.listen(
            onResult: (speechResult) {
              try {
                result = speechResult.recognizedWords.trim();
                onPartialResult?.call(result);
                
                print('🎤 Heard (basic): "$result"');
                
                if (speechResult.finalResult && result.isNotEmpty) {
                  completed = true;
                  if (!completer.isCompleted) {
                    completer.complete(result);
                  }
                }
              } catch (e) {
                print('⚠️ Error in basic onResult: $e');
              }
            },
            listenFor: Duration(seconds: timeout.inSeconds ~/ 2), // Shorter timeout
            pauseFor: const Duration(seconds: 2),
            partialResults: true,
            localeId: 'en_US',
            cancelOnError: true,
          );
        } catch (e) {
          print('❌ Approach 3 failed: $e');
          success = null;
        }
      }
      
      // Handle final failure
      if (success != true) {
        print('❌ All STT approaches failed (final success: $success)');
        if (!completer.isCompleted) {
          completer.complete('');
        }
        return '';
      }
      
      print('✅ STT started successfully with one of the approaches');
      print('💡 Elder has ${timeout.inSeconds} seconds to speak');
      
      // Wait for completion or timeout
      try {
        result = await completer.future.timeout(
          Duration(seconds: timeout.inSeconds + 10), // Extra buffer time
          onTimeout: () {
            print('⏰ STT timeout, using partial result: "$result"');
            return result;
          },
        );
      } catch (e) {
        print('⚠️ STT completion error: $e');
        result = '';
      }
      
      // Always try to stop STT
      try {
        await _stt.stop();
        print('🛑 STT stopped');
      } catch (stopError) {
        print('⚠️ Error stopping STT: $stopError');
      }
      
      print('🎤 Final result: "$result"');
      return result;
      
    } catch (e) {
      print('❌ STT completely failed: $e');
      try {
        await _stt.stop();
      } catch (stopError) {
        print('⚠️ Error stopping STT: $stopError');
      }
      if (!completer.isCompleted) {
        completer.complete('');
      }
      return '';
    }
  }
  
  /// Get optimal locale for better recognition
  static String _getOptimalLocale(String language) {
    // Use more specific locales for better accuracy
    const locales = {
      'hi': 'hi_IN',      // Hindi (India)
      'en': 'en_IN',      // English (India) - better for Indian accent
      'ta': 'ta_IN',      // Tamil (India)
      'te': 'te_IN',      // Telugu (India)
      'mr': 'mr_IN',      // Marathi (India)
      'gu': 'en_IN',      // Gujarati → Use English (India) as fallback
      'bn': 'bn_IN',      // Bengali (India)
    };
    final locale = locales[language] ?? 'en_IN';
    
    if (language == 'gu' && locale == 'en_IN') {
      print('⚠️ Gujarati not well supported, using English (India) locale');
    }
    
    return locale;
  }
  
  /// Check if speech recognition is available
  static Future<bool> isAvailable() async {
    return _sttInitialized && _stt.isAvailable;
  }
  
  /// Stop any ongoing speech recognition
  static Future<void> stop() async {
    try {
      await _stt.stop();
      print('🛑 STT stopped');
    } catch (e) {
      print('⚠️ Error stopping STT: $e');
    }
  }
  
  /// Check if microphone permission is granted
  static Future<bool> checkMicrophonePermission() async {
    try {
      // Try to get available locales - this requires microphone permission
      final locales = await _stt.locales();
      print('✅ Microphone permission check passed - got ${locales.length} locales');
      return locales.isNotEmpty;
    } catch (e) {
      print('❌ Microphone permission check failed: $e');
      return false;
    }
  }
  
  /// Get available locales for debugging
  static Future<List<String>> getAvailableLocales() async {
    try {
      final locales = await _stt.locales();
      final localeIds = locales.map((l) => l.localeId).toList();
      print('📍 Available locales: $localeIds');
      return localeIds;
    } catch (e) {
      print('⚠️ Failed to get locales: $e');
      return [];
    }
  }
  
  /// Test if microphone is working
  static Future<bool> testMicrophone() async {
    if (!_sttInitialized) {
      print('❌ STT not initialized for microphone test');
      return false;
    }
    
    try {
      print('🎤 Testing microphone...');
      
      String testResult = '';
      bool testCompleted = false;
      
      final success = await _stt.listen(
        onResult: (result) {
          testResult = result.recognizedWords;
          print('🎤 Microphone test heard: "$testResult"');
          if (result.finalResult) {
            testCompleted = true;
          }
        },
        listenFor: const Duration(seconds: 3),
        pauseFor: const Duration(seconds: 1),
        partialResults: true,
        localeId: 'en_IN',
      );
      
      if (success == true) {
        print('✅ Microphone test started successfully');
        await Future.delayed(const Duration(seconds: 4));
        await _stt.stop();
        
        if (testResult.isNotEmpty) {
          print('✅ Microphone is working - detected: "$testResult"');
          return true;
        } else {
          print('⚠️ Microphone started but no sound detected');
          return false;
        }
      } else {
        print('❌ Microphone test failed to start');
        return false;
      }
    } catch (e) {
      print('❌ Microphone test error: $e');
      return false;
    }
  }
}