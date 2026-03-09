// lib/screens/journal_screen.dart
//
// REAL CONVERSATION LOOP:
//   Init → TTS greeting (fully done) → mic opens auto
//   → elder speaks → STT → AI reply in elder's language
//   → TTS speaks reply (fully done) → mic opens auto again
//   → repeat until elder taps Done
//
// AI: POST /api/journal/converse  — Gemini with full history
// STT: speech_to_text (on-device Google)
// TTS: flutter_tts at 0.45 speed
//
// Saving: all elder turns joined as one journal entry on exit

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../config/app_config.dart';
import '../models/elder.dart';
import '../services/storage_service.dart';
import '../services/tts_service.dart';

// ── Conversation state ────────────────────────────────────────────────────────
enum _JS {
  booting,      // requesting mic permission + STT init
  greeting,     // TTS playing greeting
  idle,         // waiting for elder to tap mic
  listening,    // STT active, elder speaking
  thinking,     // waiting for AI response
  replying,     // TTS playing AI reply
  permError,    // mic permission denied
}

class JournalScreen extends StatefulWidget {
  final Elder elder;
  const JournalScreen({super.key, required this.elder});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen>
    with SingleTickerProviderStateMixin {

  final SpeechToText _stt  = SpeechToText();
  late AnimationController _pulse;

  _JS _state = _JS.booting;

  String _liveWords  = '';   // live STT transcript shown while listening
  String _permMsg    = '';

  // Chat history shown on screen
  final List<_Msg> _chat = [];
  // Gemini multi-turn history (sent to backend)
  final List<Map<String, dynamic>> _history = [];

  // ── Locale ────────────────────────────────────────────────────────────────
  String get _lang => widget.elder.language;

  String get _ttsLocale {
    const m = {'hi':'hi-IN','en':'en-IN','mr':'mr-IN',
                'gu':'gu-IN','ta':'ta-IN','te':'te-IN','bn':'bn-IN'};
    return m[_lang] ?? 'en-IN';
  }

  String get _sttLocale {
    const m = {'hi':'hi_IN','en':'en_IN','mr':'mr_IN',
                'ta':'ta_IN','te':'te_IN','bn':'bn_IN','gu':'gu_IN'};
    return m[_lang] ?? 'en_IN';
  }

  String _l(Map<String, String> m) => m[_lang] ?? m['en']!;

  // ── Localized greeting ────────────────────────────────────────────────────
  String get _greeting => _l({
    'en': 'Hello ${widget.elder.name}. How are you feeling today? I am here to listen.',
    'hi': 'नमस्ते ${widget.elder.name}। आज आप कैसा महसूस कर रहे हैं? मैं सुनने के लिए यहाँ हूँ।',
    'gu': 'નમસ્તે ${widget.elder.name}. આજે તમે કેવું અનુભવો છો? હું સાંભળવા અહીં છું.',
    'mr': 'नमस्कार ${widget.elder.name}. आज तुम्हाला कसे वाटते? मी ऐकायला आहे.',
    'ta': 'வணக்கம் ${widget.elder.name}. இன்று எப்படி உணர்கிறீர்கள்? நான் கேட்க இங்கே இருக்கிறேன்.',
    'te': 'నమస్కారం ${widget.elder.name}. ఈరోజు ఎలా ఉన్నారు? నేను వినడానికి ఇక్కడ ఉన్నాను.',
    'bn': 'নমস্কার ${widget.elder.name}. আজ কেমন অনুভব করছেন? আমি শুনতে এখানে আছি।',
  });

  // ── Init ──────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _boot();
  }

  Future<void> _boot() async {
    // 1. Mic permission
    final status = await Permission.microphone.request();
    if (!mounted) return;

    if (status.isDenied || status.isPermanentlyDenied) {
      setState(() {
        _state   = _JS.permError;
        _permMsg = status.isPermanentlyDenied
            ? 'Microphone access permanently denied.\nGo to Settings → Apps → Silver-Mate → Permissions → Microphone.'
            : 'Microphone permission denied. Tap Try Again.';
      });
      return;
    }

    // 2. STT init
    await _stt.initialize(
      onError: (e) {
        // Ignore common non-fatal errors
        if (e.errorMsg == 'error_no_match' ||
            e.errorMsg == 'error_speech_timeout') return;
        if (mounted && _state == _JS.listening) {
          setState(() => _state = _JS.idle);
        }
      },
      onStatus: (s) {
        if (!mounted) return;
        if ((s == 'done' || s == 'notListening') &&
            _state == _JS.listening) {
          setState(() => _state = _JS.idle);
          _onSpeechFinished();
        }
      },
    );

    // 3. Play greeting (TTS blocks until fully done)
    setState(() => _state = _JS.greeting);
    await TtsService.speak(_greeting, locale: _ttsLocale);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    // 4. Auto-open mic after greeting
    setState(() => _state = _JS.idle);
    await _startListening();
  }

  // ── Start listening ───────────────────────────────────────────────────────
  Future<void> _startListening() async {
    if (_state == _JS.greeting || _state == _JS.replying ||
        _state == _JS.thinking || _state == _JS.booting) return;

    setState(() { _liveWords = ''; _state = _JS.listening; });

    final ok = await _stt.listen(
      onResult: (r) {
        if (mounted) setState(() => _liveWords = r.recognizedWords);
      },
      listenFor:     const Duration(seconds: 120),
      pauseFor:      const Duration(seconds: 5),
      localeId:      _sttLocale,
      cancelOnError: false,
      partialResults: true,
    );

    // bool? — null-safe
    if (ok != true && mounted) {
      setState(() => _state = _JS.idle);
    }
  }

  // ── Mic button tap ────────────────────────────────────────────────────────
  Future<void> _onMicTap() async {
    switch (_state) {
      case _JS.listening:
        await _stt.stop();
        setState(() => _state = _JS.idle);
        _onSpeechFinished();
        break;
      case _JS.idle:
        await _startListening();
        break;
      default:
        break; // ignore taps during greeting / thinking / replying
    }
  }

  // ── Elder finished speaking ───────────────────────────────────────────────
  Future<void> _onSpeechFinished() async {
    final said = _liveWords.trim();
    if (said.isEmpty) return;

    setState(() {
      _liveWords = '';
      _chat.add(_Msg(isUser: true, text: said));
      _state = _JS.thinking;
    });
    _history.add({'role': 'user', 'parts': said});

    // Get AI reply
    final reply = await _fetchReply(said);
    if (!mounted) return;

    setState(() {
      _chat.add(_Msg(isUser: false, text: reply));
      _state = _JS.replying;
    });
    _history.add({'role': 'model', 'parts': reply});

    // Speak AI reply (blocks until done)
    await TtsService.speak(reply, locale: _ttsLocale);
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    // Auto-reopen mic → conversation loop continues
    setState(() => _state = _JS.idle);
    await _startListening();
  }

  // ── Backend call ──────────────────────────────────────────────────────────
  Future<String> _fetchReply(String message) async {
    try {
      print('🤖 Fetching AI reply for: "${message.substring(0, message.length > 50 ? 50 : message.length)}..."');
      print('   Elder ID: ${widget.elder.id}, Language: $_lang');
      
      final token = await StorageService.getToken();
      final resp  = await http.post(
        Uri.parse('${AppConfig.baseUrl}/api/journal/converse'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'elder_id': widget.elder.id,
          'message':  message,
          'language': _lang,
          // Send history MINUS the message just added (already in message field)
          'history': _history.length > 1
              ? _history.sublist(0, _history.length - 1)
              : [],
        }),
      ).timeout(const Duration(seconds: 30));

      print('📥 Response status: ${resp.statusCode}');
      
      if (resp.statusCode == 200) {
        final reply = jsonDecode(resp.body)['reply'] as String? ?? _offlineReply;
        print('✅ AI reply received: "${reply.substring(0, reply.length > 50 ? 50 : reply.length)}..."');
        return reply;
      } else {
        print('❌ Server error: ${resp.statusCode} - ${resp.body}');
        return _offlineReply;
      }
    } catch (e) {
      print('❌ Error fetching reply: $e');
      return _offlineReply;
    }
  }

  String get _offlineReply => _l({
    'en': 'I understand. Thank you for sharing. Would you like to tell me more?',
    'hi': 'मैं समझता हूँ। आपने जो बताया उसके लिए धन्यवाद। क्या आप और कहना चाहेंगे?',
    'gu': 'હું સમજું છું. તમે જે કહ્યું તેના માટે ધન્યવાદ. શું તમે વધુ કહેવા માગો છો?',
    'mr': 'मला समजले. तुम्ही सांगितल्याबद्दल धन्यवाद. आणखी काही सांगायचे आहे का?',
    'ta': 'நான் புரிந்துகொண்டேன். பகிர்ந்தமைக்கு நன்றி. இன்னும் சொல்ல விரும்புகிறீர்களா?',
    'te': 'నాకు అర్థమైంది. పంచుకున్నందుకు ధన్యవాదాలు. ఇంకా చెప్పాలనుకుంటున్నారా?',
    'bn': 'আমি বুঝেছি। ভাগ করে নেওয়ার জন্য ধন্যবাদ। আরো বলতে চান?',
  });

  // ── Save session on exit ──────────────────────────────────────────────────
  Future<void> _saveAndExit() async {
    // Stop any active listening
    if (_state == _JS.listening) await _stt.stop();
    await TtsService.stop();

    final userTurns = _chat.where((m) => m.isUser).map((m) => m.text).join(' ');
    if (userTurns.trim().isNotEmpty) {
      try {
        final token = await StorageService.getToken();
        await http.post(
          Uri.parse('${AppConfig.baseUrl}/api/journal/entry'),
          headers: {
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'elder_id': widget.elder.id,
            'raw_text': userTurns,
            'language': _lang,
          }),
        ).timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _saveAndExit();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0524),
        appBar: AppBar(
          backgroundColor: const Color(0xFF150830),
          leading: const SizedBox.shrink(),
          title: Row(children: [
            const Icon(Icons.smart_toy_rounded,
              color: Color(0xFFB57BFF), size: 20),
            const SizedBox(width: 8),
            Text('Talking with ${widget.elder.name}',
              style: const TextStyle(fontSize: 15)),
          ]),
          actions: [
            TextButton(
              onPressed: (_state == _JS.thinking || _state == _JS.greeting)
                  ? null : _saveAndExit,
              child: const Text('Done',
                style: TextStyle(color: Color(0xFF10B981),
                  fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        body: Column(children: [

          // ── Chat ─────────────────────────────────────────────────────────
          Expanded(
            child: _chat.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    itemCount: _chat.length,
                    reverse: false,
                    itemBuilder: (_, i) => _buildBubble(_chat[i]),
                  ),
          ),

          // ── Live transcript ───────────────────────────────────────────────
          if (_liveWords.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF7C3AED).withOpacity(0.35)),
              ),
              child: Text(_liveWords,
                style: const TextStyle(
                  color: Colors.white60, fontSize: 14,
                  fontStyle: FontStyle.italic)),
            ),

          // ── Thinking indicator ────────────────────────────────────────────
          if (_state == _JS.thinking)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFFB57BFF)),
                  ),
                  const SizedBox(width: 10),
                  Text(_l({
                    'en':'Thinking...','hi':'सोच रहे हैं...',
                    'gu':'વિચારી રહ્યા છે...','mr':'विचार करत आहे...',
                    'ta':'யோசிக்கிறேன்...','te':'ఆలోచిస్తున్నాను...',
                    'bn':'ভাবছি...',
                  }), style: const TextStyle(
                    color: Color(0xFFB57BFF), fontSize: 13)),
                ]),
            ),

          // ── Mic button + status ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 36),
            child: Column(children: [

              // Permission error
              if (_state == _JS.permError)
                _buildPermError()
              else ...[

                // Mic circle
                GestureDetector(
                  onTap: _onMicTap,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, child) => Transform.scale(
                      scale: _state == _JS.listening
                          ? 1.0 + _pulse.value * 0.13 : 1.0,
                      child: child,
                    ),
                    child: Container(
                      width: 88, height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _micColor,
                        boxShadow: [BoxShadow(
                          color: _micColor.withOpacity(0.5),
                          blurRadius: _state == _JS.listening ? 32 : 12,
                          spreadRadius: _state == _JS.listening ? 6 : 2,
                        )],
                      ),
                      child: _state == _JS.booting
                          ? const Padding(padding: EdgeInsets.all(26),
                              child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                          : Icon(_micIcon, color: Colors.white, size: 42),
                    ),
                  ),
                ),

                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(_statusText,
                    key: ValueKey(_statusText),
                    style: TextStyle(color: _micColor,
                      fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    String msg;
    Color  col;
    IconData ico;

    switch (_state) {
      case _JS.booting:
        msg = 'Setting up...'; col = Colors.white38;
        ico = Icons.hourglass_top_rounded;
        break;
      case _JS.greeting:
        msg = _l({'en':'Greeting you...','hi':'अभिवादन हो रहा है...',
                   'gu':'અભિવાદન...','mr':'अभिवादन...','ta':'வாழ்த்து...',
                   'te':'శుభాకాంక్షలు...','bn':'শুভেচ্ছা...'});
        col = Colors.orange; ico = Icons.volume_up_rounded;
        break;
      default:
        msg = _l({'en':'Tap mic to start talking',
                   'hi':'बात करने के लिए माइक दबाएं',
                   'gu':'વાત કરવા માટે માઇક દબાવો',
                   'mr':'बोलण्यासाठी मायक्रोफोन दाबा',
                   'ta':'பேச மைக்ரோஃபோனை அழுத்துங்கள்',
                   'te':'మాట్లాడటానికి మైక్ నొక్కండి',
                   'bn':'কথা বলতে মাইক চাপুন'});
        col = Colors.white38; ico = Icons.mic_rounded;
    }

    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(ico, color: col, size: 56),
        const SizedBox(height: 14),
        Text(msg, style: TextStyle(color: col, fontSize: 15),
          textAlign: TextAlign.center),
      ],
    ));
  }

  // ── Chat bubble ───────────────────────────────────────────────────────────
  Widget _buildBubble(_Msg msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!msg.isUser) ...[
            Container(
              width: 30, height: 30,
              margin: const EdgeInsets.only(right: 6, bottom: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withOpacity(0.3),
                borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.smart_toy_rounded,
                color: Color(0xFFB57BFF), size: 16),
            ),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: msg.isUser
                    ? const Color(0xFF7C3AED).withOpacity(0.28)
                    : Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(16),
                  topRight:    const Radius.circular(16),
                  bottomLeft:  Radius.circular(msg.isUser ? 16 : 4),
                  bottomRight: Radius.circular(msg.isUser ? 4  : 16),
                ),
                border: Border.all(color: msg.isUser
                    ? const Color(0xFF7C3AED).withOpacity(0.45)
                    : Colors.white.withOpacity(0.09)),
              ),
              child: Text(msg.text, style: const TextStyle(
                color: Colors.white, fontSize: 15, height: 1.45)),
            ),
          ),
          if (msg.isUser) const SizedBox(width: 36),
        ],
      ),
    );
  }

  // ── Permission error ──────────────────────────────────────────────────────
  Widget _buildPermError() => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.orange.withOpacity(0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.orange)),
    child: Column(children: [
      const Icon(Icons.mic_off_rounded, color: Colors.orange, size: 32),
      const SizedBox(height: 6),
      Text(_permMsg, textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.orange, fontSize: 12, height: 1.4)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        ElevatedButton(
          onPressed: () async {
            setState(() { _state = _JS.booting; _permMsg = ''; });
            await _boot();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange, foregroundColor: Colors.white),
          child: const Text('Try Again'),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: openAppSettings,
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: const BorderSide(color: Colors.orange)),
          child: const Text('Settings'),
        ),
      ]),
    ]),
  );

  // ── Mic appearance helpers ────────────────────────────────────────────────
  Color get _micColor {
    switch (_state) {
      case _JS.greeting:
      case _JS.replying:  return Colors.orange;
      case _JS.listening: return const Color(0xFF10B981);
      case _JS.thinking:  return const Color(0xFFB57BFF);
      case _JS.permError:
      case _JS.booting:   return Colors.grey.shade600;
      default:            return const Color(0xFF7C3AED);
    }
  }

  IconData get _micIcon {
    switch (_state) {
      case _JS.greeting:
      case _JS.replying:  return Icons.volume_up_rounded;
      case _JS.listening: return Icons.stop_rounded;
      case _JS.thinking:  return Icons.hourglass_top_rounded;
      case _JS.permError: return Icons.mic_off_rounded;
      default:            return Icons.mic_rounded;
    }
  }

  String get _statusText {
    switch (_state) {
      case _JS.booting:   return 'Setting up...';
      case _JS.greeting:  return 'Greeting you...';
      case _JS.listening: return _l({'en':'Listening — tap to stop',
                                     'hi':'सुन रहा हूँ — रोकने के लिए टैप करें',
                                     'gu':'સાંભળી રહ્યો છું — રોકવા ટેપ કરો',
                                     'mr':'ऐकत आहे — थांबवण्यासाठी टॅप करा',
                                     'ta':'கேட்கிறேன் — நிறுத்த தட்டுங்கள்',
                                     'te':'వింటున్నాను — ఆపడానికి నొక్కండి',
                                     'bn':'শুনছি — থামাতে ট্যাপ করুন'});
      case _JS.thinking:  return _l({'en':'Getting reply...','hi':'जवाब आ रहा है...',
                                     'gu':'જવાબ આવી રહ્યો છે...','mr':'उत्तर येत आहे...',
                                     'ta':'பதில் வருகிறது...','te':'సమాధానం వస్తోంది...',
                                     'bn':'উত্তর আসছে...'});
      case _JS.replying:  return _l({'en':'Listen...','hi':'सुनें...',
                                     'gu':'સાંભળો...','mr':'ऐका...',
                                     'ta':'கேளுங்கள்...','te':'వినండి...',
                                     'bn':'শুনুন...'});
      case _JS.permError: return 'Microphone access needed';
      case _JS.idle:      return _chat.isEmpty
          ? _l({'en':'Tap mic to start','hi':'माइक दबाएं','gu':'માઇક દબાવો',
                'mr':'मायक्रोफोन दाबा','ta':'மைக் அழுத்துங்கள்',
                'te':'మైక్ నొక్కండి','bn':'মাইক চাপুন'})
          : _l({'en':'Tap mic to continue','hi':'जारी रखने के लिए माइक दबाएं',
                'gu':'ચાલુ રાખવા માઇક દબાવો','mr':'पुढे बोलण्यासाठी मायक्रोफोन दाबा',
                'ta':'தொடர மைக் அழுத்துங்கள்','te':'కొనసాగించడానికి మైక్ నొక్కండి',
                'bn':'চালিয়ে যেতে মাইক চাপুন'});
    }
  }

  @override
  void dispose() {
    _stt.cancel();
    _pulse.dispose();
    super.dispose();
  }
}

class _Msg {
  final bool   isUser;
  final String text;
  _Msg({required this.isUser, required this.text});
}