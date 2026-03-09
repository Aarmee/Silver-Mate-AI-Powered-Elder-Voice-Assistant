import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class WhisperSpeechService {
  static FlutterSoundRecorder? _recorder;
  static bool _isRecording = false;
  static String? _recordingPath;
  
  /// Initialize the service and request permissions
  static Future<bool> initialize() async {
    try {
      print('🎤 Initializing Whisper speech service...');
      
      // Request microphone permission
      final status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) {
        print('❌ Microphone permission denied');
        return false;
      }
      
      print('✅ Microphone permission granted');
      
      // Initialize recorder
      _recorder = FlutterSoundRecorder();
      await _recorder!.openRecorder();
      
      print('📱 Recorder initialized successfully');
      return true;
    } catch (e) {
      print('❌ Whisper service initialization failed: $e');
      return false;
    }
  }
  
  /// Record audio and transcribe using Whisper API
  static Future<String> listen({
    required String language,
    required int elderId,
    Duration timeout = const Duration(seconds: 10),
    Function(String)? onPartialResult,
  }) async {
    try {
      print('🎤 Starting Whisper recording for ${timeout.inSeconds} seconds...');
      
      if (_recorder == null) {
        print('❌ Recorder not initialized');
        return '';
      }
      
      // Get temporary directory for recording
      final tempDir = await getTemporaryDirectory();
      _recordingPath = '${tempDir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.wav';
      
      // Start recording
      await _recorder!.startRecorder(
        toFile: _recordingPath,
        codec: Codec.pcm16WAV,
        sampleRate: 16000,
        numChannels: 1,
      );
      
      _isRecording = true;
      print('🔴 Recording started...');
      
      // Show countdown to user
      for (int i = timeout.inSeconds; i > 0; i--) {
        if (!_isRecording) break;
        onPartialResult?.call('Recording... ${i}s remaining');
        await Future.delayed(const Duration(seconds: 1));
      }
      
      // Stop recording
      final path = await _recorder!.stopRecorder();
      _isRecording = false;
      
      if (path == null || path.isEmpty) {
        print('❌ Recording failed - no file created');
        return '';
      }
      
      print('✅ Recording completed: $path');
      
      // Transcribe using Whisper API
      onPartialResult?.call('Processing speech...');
      final transcription = await _transcribeWithWhisper(path, language);
      
      // Clean up recording file
      try {
        await File(path).delete();
      } catch (e) {
        print('⚠️ Failed to delete recording file: $e');
      }
      
      return transcription;
      
    } catch (e) {
      print('❌ Whisper recording failed: $e');
      await _stopRecording();
      return '';
    }
  }
  
  /// Transcribe audio file using Whisper API
  static Future<String> _transcribeWithWhisper(String audioPath, String language) async {
    try {
      print('🤖 Transcribing with Whisper API...');
      
      final audioFile = File(audioPath);
      if (!await audioFile.exists()) {
        print('❌ Audio file does not exist: $audioPath');
        return '';
      }
      
      final fileSize = await audioFile.length();
      print('📁 Audio file size: ${fileSize} bytes');
      
      if (fileSize < 1000) { // Less than 1KB probably means no audio
        print('⚠️ Audio file too small, probably no speech recorded');
        return '';
      }
      
      // Prepare multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('http://10.150.209.74:8000/api/speech/transcribe'),
      );
      
      // Add audio file
      request.files.add(
        await http.MultipartFile.fromPath(
          'audio',
          audioPath,
          filename: 'recording.wav',
        ),
      );
      
      // Add language parameter
      request.fields['language'] = language;
      request.fields['elder_id'] = '12'; // Use current elder ID
      
      print('📤 Sending audio to Whisper API...');
      
      // Send request with timeout
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Whisper API timeout', const Duration(seconds: 30));
        },
      );
      
      final response = await http.Response.fromStream(streamedResponse);
      
      print('📥 Whisper API response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final transcription = data['text']?.toString().trim() ?? '';
        
        print('✅ Whisper transcription: "$transcription"');
        return transcription;
      } else {
        print('❌ Whisper API error: ${response.statusCode} - ${response.body}');
        return '';
      }
      
    } catch (e) {
      print('❌ Whisper transcription failed: $e');
      return '';
    }
  }
  
  /// Stop recording if in progress
  static Future<void> _stopRecording() async {
    if (_isRecording && _recorder != null) {
      try {
        await _recorder!.stopRecorder();
        _isRecording = false;
        print('🛑 Recording stopped');
      } catch (e) {
        print('⚠️ Error stopping recording: $e');
      }
    }
  }
  
  /// Check if currently recording
  static bool get isRecording => _isRecording;
  
  /// Stop any ongoing recording
  static Future<void> stop() async {
    await _stopRecording();
    if (_recorder != null) {
      try {
        await _recorder!.closeRecorder();
        _recorder = null;
      } catch (e) {
        print('⚠️ Error closing recorder: $e');
      }
    }
  }
}