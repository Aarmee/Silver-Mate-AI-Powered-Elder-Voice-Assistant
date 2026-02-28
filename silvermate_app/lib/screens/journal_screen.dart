import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/elder.dart';
import '../models/journal_entry.dart';
import '../services/api_service.dart';
import '../services/tts_service.dart';

class JournalScreen extends StatefulWidget {
  final Elder elder;
  const JournalScreen({super.key, required this.elder});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen>
    with SingleTickerProviderStateMixin {
  final SpeechToText _stt = SpeechToText();

  late AnimationController _pulseController;

  bool _sttReady = false;
  bool _listening = false;
  bool _saving = false;

  String _spokenText = '';
  JournalEntry? _entry;
  String? _error;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _initSpeech();
    _speakGreeting();
  }

  Future<void> _initSpeech() async {
    final available = await _stt.initialize(
      onError: (_) => setState(() => _listening = false),
    );

    setState(() => _sttReady = available);
  }

  Future<void> _speakGreeting() async {
    await Future.delayed(const Duration(milliseconds: 600));
    await TtsService.speak(
      "Hello ${widget.elder.name}. How are you feeling today? "
      "Press the microphone and share your thoughts.",
    );
  }

  Future<void> _toggleListening() async {
    if (_saving) return;

    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);

      if (_spokenText.trim().isNotEmpty) {
        await _saveJournal();
      }
    } else {
      setState(() {
        _spokenText = '';
        _entry = null;
        _error = null;
      });

      final started = await _stt.listen(
        onResult: (result) {
          setState(() {
            _spokenText = result.recognizedWords;
          });
        },
        listenFor: const Duration(seconds: 120),
        pauseFor: const Duration(seconds: 5),
      );

      setState(() => _listening = started);
    }
  }

  Future<void> _saveJournal() async {
    if (_spokenText.trim().isEmpty) return;

    setState(() => _saving = true);

    try {
      final entry =
          await ApiService.saveJournal(widget.elder.id, _spokenText.trim());

      setState(() => _entry = entry);

      await TtsService.speak(
        "Thank you for sharing. Your message has been saved.",
      );
    } catch (_) {
      setState(() => _error = "Could not save. Please check connection.");
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Talk to Assistant"),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: _speakGreeting,
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Status Text
              Text(
                _listening
                    ? "🎙️ Listening..."
                    : _saving
                        ? "Saving your message..."
                        : _entry != null
                            ? "Message saved successfully!"
                            : _sttReady
                                ? "Press mic to start speaking"
                                : "Microphone not available",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 36),

              // Mic Button
              GestureDetector(
                onTap: _toggleListening,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (_, child) => Transform.scale(
                    scale: _listening
                        ? 1.0 + (_pulseController.value * 0.12)
                        : 1.0,
                    child: child,
                  ),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _listening
                          ? Colors.green
                          : const Color(0xFF7C3AED),
                    ),
                    child: _saving
                        ? const Padding(
                            padding: EdgeInsets.all(30),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _listening
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            color: Colors.white,
                            size: 50,
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Spoken Text Box
              if (_spokenText.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _spokenText,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),

              const SizedBox(height: 14),

              // Error
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),

              const Spacer(),

              if (_entry != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _entry = null;
                      _spokenText = '';
                      _error = null;
                    });
                  },
                  child: const Text("Record another entry"),
                )
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _stt.cancel();
    _pulseController.dispose();
    super.dispose();
  }
}