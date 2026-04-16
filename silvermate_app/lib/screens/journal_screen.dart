import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';
import '../models/elder.dart';
import '../services/api_service.dart';
import '../services/tts_service.dart';
import '../widgets/app_theme.dart';

class _Msg {
  final String  text;
  final bool    isElder;
  final String? intent;
  const _Msg({required this.text, required this.isElder, this.intent});
}

/// JournalScreen — Voice Conversation
/// ─────────────────────────────────────
/// FULLY MANUAL mic control.
/// Elder presses mic → speaks → presses mic again to stop → AI replies.
/// No auto-listen to avoid error_no_match loops on certain devices.
class JournalScreen extends StatefulWidget {
  final Elder elder;
  const JournalScreen({super.key, required this.elder});
  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen>
    with TickerProviderStateMixin {

  final stt.SpeechToText _speech = stt.SpeechToText();
  final ScrollController _scroll = ScrollController();
  late AnimationController _pulse;

  bool   _sttReady    = false;
  bool   _listening   = false;
  bool   _thinking    = false;
  bool   _ttsSpeaking = false;
  String _liveText    = '';
  String _statusMsg   = '';

  final List<Map<String, String>> _context  = [];
  final List<_Msg>                _messages = [];

  // ── Language tables ────────────────────────────────────────────────────────
  static const Map<String, Map<String, String>> _timeGreet = {
    'hi': {'m':'सुप्रभात',      'a':'नमस्ते',        'e':'शुभ संध्या'},
    'mr': {'m':'सुप्रभात',      'a':'नमस्कार',       'e':'शुभ संध्याकाळ'},
    'gu': {'m':'સુપ્રભાત',      'a':'નમસ્તે',         'e':'શુભ સાંજ'},
    'ta': {'m':'காலை வணக்கம்', 'a':'மதிய வணக்கம்',  'e':'மாலை வணக்கம்'},
    'te': {'m':'శుభోదయం',       'a':'నమస్కారం',       'e':'శుభ సాయంత్రం'},
    'bn': {'m':'সুপ্রভাত',      'a':'নমস্কার',        'e':'শুভ সন্ধ্যা'},
    'en': {'m':'Good morning',  'a':'Good afternoon', 'e':'Good evening'},
  };

  static const Map<String, String> _greetBody = {
    'hi': '{g}, {n}जी! मैं आपका Silver-Mate साथी हूँ। '
          'नीचे माइक बटन दबाकर बोलें।',
    'mr': '{g}, {n}! मी तुमचा Silver-Mate सोबती आहे. '
          'खाली मायक्रोफोन बटण दाबून बोला.',
    'gu': '{g}, {n}! હું તમારો Silver-Mate સાથી છું. '
          'નીચે માઇક બટન દબાવીને બોલો.',
    'ta': '{g}, {n}! நான் உங்கள் Silver-Mate தோழன். '
          'கீழே மைக் பட்டனை அழுத்தி பேசுங்கள்.',
    'te': '{g}, {n}! నేను మీ Silver-Mate తోడు. '
          'కింద మైక్ బటన్ నొక్కి మాట్లాడండి.',
    'bn': '{g}, {n}! আমি আপনার Silver-Mate সঙ্গী। '
          'নিচে মাইক বোতাম চেপে বলুন।',
    'en': '{g}, {n}! I am your Silver-Mate companion. '
          'Press the mic button below to speak.',
  };

  String _buildGreeting() {
    final h    = DateTime.now().hour;
    final part = h < 12 ? 'm' : h < 17 ? 'a' : 'e';
    final lang = widget.elder.language;
    final g    = (_timeGreet[lang] ?? _timeGreet['en']!)[part]!;
    final tmpl = _greetBody[lang] ?? _greetBody['en']!;
    return tmpl.replaceAll('{g}', g).replaceAll('{n}', widget.elder.name);
  }

  // STT locale for speech_to_text (uses underscores)
  String get _sttLocale {
    const m = {
      'hi':'hi-IN', 'en':'en-IN', 'mr':'mr-IN',
      'gu':'gu-IN', 'ta':'ta-IN', 'te':'te-IN', 'bn':'bn-IN',
    };
    return m[widget.elder.language] ?? 'hi-IN';
  }

  // ── Init ───────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);

    TtsService.onStart    = () { if (mounted) setState(() => _ttsSpeaking = true); };
    TtsService.onComplete = () { if (mounted) setState(() => _ttsSpeaking = false); };

    _initAll();
  }

  Future<void> _initAll() async {
    await _requestMicPermission();
    await _initStt();
    await Future.delayed(const Duration(milliseconds: 700));
    await _greet();
  }

  // ── Mic permission ─────────────────────────────────────────────────────────
  Future<void> _requestMicPermission() async {
    final status = await Permission.microphone.status;
    if (!status.isGranted) {
      final result = await Permission.microphone.request();
      if (result.isPermanentlyDenied) {
        openAppSettings();
      }
    }
  }

  // ── STT init ───────────────────────────────────────────────────────────────
  Future<void> _initStt() async {
    final ok = await _speech.initialize(
      onError: (err) {
        debugPrint('STT error: ${err.errorMsg}');
        if (!mounted) return;
        // On any error, just stop — user must tap mic again
        setState(() { _listening = false; _liveText = ''; });
      },
      onStatus: (status) {
        debugPrint('STT status: $status');
        if (!mounted) return;
        // Only act on 'done' — ignore 'notListening' to avoid double-firing
        if (status == 'done') {
          if (_listening) {
            final captured = _liveText.trim();
            setState(() { _listening = false; _liveText = ''; }); // always clear
            if (captured.length > 3 && !_ttsSpeaking) {
              _onElderSpoke(captured);
            }
            // If empty → do nothing, wait for elder to tap mic again
          }
        }
      },
    );
    if (mounted) setState(() => _sttReady = ok);
    debugPrint('STT initialized: $ok');
  }

  // ── Greet in language ─────────────────────────────────────────────────────
  Future<void> _greet() async {
    final text = _buildGreeting();
    _addAI(text, intent: 'GREETING');
    setState(() => _ttsSpeaking = true);
    await TtsService.speak(text, locale: widget.elder.ttsLocale);
    await TtsService.waitUntilDone();
    if (mounted) setState(() { _ttsSpeaking = false; _statusMsg = ''; });
    // NO auto-start — elder taps mic manually
  }

  // ── Mic tap ────────────────────────────────────────────────────────────────
  Future<void> _onMicTap() async {
    if (_ttsSpeaking || _thinking) return;

    if (_listening) {
      // Mark as not listening FIRST — so onStatus 'done' callback skips it
      final captured = _liveText.trim();
      setState(() { _listening = false; _liveText = ''; });
      await _speech.stop();

      if (captured.length > 3) {
        await _onElderSpoke(captured);
      }
      // Nothing captured → stay idle, no AI call
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    if (!_sttReady) {
      _setStatus('⚠️ Speech recognition not ready');
      return;
    }

    final granted = await Permission.microphone.isGranted;
    if (!granted) {
      await _requestMicPermission();
      _setStatus('⚠️ Microphone permission needed');
      return;
    }

    setState(() {
      _liveText  = '';
      _listening = true;
      _statusMsg = '';
    });

    try {
      await _speech.listen(
        onResult: (result) {
          if (mounted) setState(() => _liveText = result.recognizedWords);
        },
        localeId:      _sttLocale,
        listenFor:     const Duration(seconds: 60),
        pauseFor:      const Duration(seconds: 5),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError:  false,
          listenMode:     stt.ListenMode.dictation,  // dictation mode works better on more devices
        ),
      );
    } catch (e) {
      debugPrint('STT listen() threw: $e');
      if (mounted) setState(() => _listening = false);
    }
  }

  // ── Strip reasoning tags from AI reply ────────────────────────────────────
  String _cleanReply(String text) {
    // Remove <think>...</think> blocks (deepseek-r1 / reasoning models)
    text = text.replaceAll(RegExp(r'<think>.*?</think>', dotAll: true), '');
    // Remove stray <think> tags
    text = text.replaceAll(RegExp(r'</?think>'), '');
    // Remove markdown bold
    text = text.replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'$1');
    // Remove leading labels
    text = text.replaceAll(RegExp(r'^(Reply|Response|Answer)\s*:\s*', caseSensitive: false), '');
    // Collapse newlines
    text = text.replaceAll(RegExp(r'\n+'), ' ');
    return text.trim();
  }

  // ── Process speech → AI ────────────────────────────────────────────────────
  Future<void> _onElderSpoke(String text) async {
    if (_thinking) return;
    setState(() {
      _thinking  = true;
      _liveText  = '';
      _statusMsg = '';
    });
    _addElder(text);
    _setStatus('✨ Thinking...');

    try {
      final result = await ApiService.conversationTurn(
        elderId:  widget.elder.id,
        text:     text,
        language: widget.elder.language,
        context:  List.from(_context),
      );

      // Clean any reasoning artifacts from reply before showing/speaking
      final reply  = _cleanReply(result['reply']  as String? ?? '');
      final intent =  result['intent'] as String? ?? 'JOURNAL';

      if (reply.isEmpty) throw Exception('Empty reply');

      _context.add({'role': 'user',      'content': text});
      _context.add({'role': 'assistant', 'content': reply});
      if (_context.length > 12) _context.removeRange(0, 2);

      _addAI(reply, intent: intent);
      setState(() { _thinking = false; _statusMsg = ''; });

      if (intent == 'MUSIC') { await _handleMusic(); return; }
      if (intent == 'CALL')  { _handleCall(); return; }

      // Speak the reply
      setState(() => _ttsSpeaking = true);
      await TtsService.speak(reply, locale: widget.elder.ttsLocale);
      await TtsService.waitUntilDone();
      if (mounted) setState(() => _ttsSpeaking = false);
      // Mic does NOT auto-restart — elder taps again when ready

    } catch (e) {
      setState(() { _thinking = false; _statusMsg = ''; });
      debugPrint('AI error: $e');
      // Only show apology for real API errors (not empty text)
      final errMsg = _errMsg();
      _addAI(errMsg, intent: 'ERROR');
      setState(() => _ttsSpeaking = true);
      await TtsService.speak(errMsg, locale: widget.elder.ttsLocale);
      await TtsService.waitUntilDone();
      if (mounted) setState(() => _ttsSpeaking = false);
    }
  }

  String _errMsg() {
    const m = {
      'hi': 'माफ करें, कुछ गड़बड़ हो गई। कृपया फिर से बोलें।',
      'mr': 'माफ करा, काहीतरी चूक झाली. पुन्हा बोला.',
      'gu': 'માફ કરજો, ભૂલ થઈ. ફરીથી બોલો.',
      'ta': 'மன்னிக்கவும், தவறு நடந்தது. மீண்டும் பேசுங்கள்.',
      'te': 'క్షమించండి, తప్పు జరిగింది. మళ్ళీ మాట్లాడండి.',
      'bn': 'দুঃখিত, ভুল হয়েছে। আবার বলুন।',
      'en': 'Sorry, something went wrong. Please try again.',
    };
    return m[widget.elder.language] ?? m['en']!;
  }

  Future<void> _handleMusic() async {
    final q = Uri.encodeComponent({
      'hi':'hindi bhajan devotional songs',
      'mr':'marathi bhakti geet',
      'gu':'gujarati bhajan',
      'ta':'tamil devotional songs',
      'te':'telugu devotional songs',
      'bn':'bengali devotional songs',
      'en':'devotional songs for elderly',
    }[widget.elder.language] ?? 'hindi bhajan');
    await launchUrl(
        Uri.parse('https://www.youtube.com/results?search_query=$q'),
        mode: LaunchMode.externalApplication);
  }

  void _handleCall() {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Call Family',
          style: TextStyle(color: AppColors.textHi, fontSize: 20, fontWeight: FontWeight.w800)),
      content: TextField(
        controller: ctrl, keyboardType: TextInputType.phone, autofocus: true,
        style: const TextStyle(color: AppColors.textHi, fontSize: 18, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          hintText: 'Enter phone number',
          hintStyle: const TextStyle(color: AppColors.textLo),
          prefixIcon: const Icon(Icons.phone_rounded, color: AppColors.amber),
          filled: true, fillColor: AppColors.surface2,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMd))),
        GestureDetector(
          onTap: () { Navigator.pop(context); if (ctrl.text.trim().isNotEmpty) launchUrl(Uri.parse('tel:${ctrl.text.trim()}')); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(gradient: AppGradients.amber, borderRadius: BorderRadius.circular(12)),
            child: const Text('Call', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))),
      ],
    ));
  }

  void _addElder(String t) {
    setState(() => _messages.add(_Msg(text: t, isElder: true)));
    _scrollDown();
  }

  void _addAI(String t, {String? intent}) {
    setState(() => _messages.add(_Msg(text: t, isElder: false, intent: intent)));
    _scrollDown();
  }

  void _setStatus(String m) { if (mounted) setState(() => _statusMsg = m); }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  });

  // ── UI ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        color: AppColors.bg,
        child: SafeArea(child: Column(children: [
          _appBar(),
          Expanded(child: _messages.isEmpty
              ? _emptyState()
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) =>
                      _Bubble(msg: _messages[i], elder: widget.elder))),
          if (_liveText.isNotEmpty) _transcriptBar(),
          if (_statusMsg.isNotEmpty || _thinking) _statusBar(),
          _micBar(),
        ])),
      ),
    );
  }

  Widget _appBar() => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Row(children: [
      GestureDetector(
        onTap: () { TtsService.stop(); Navigator.pop(context); },
        child: Container(width: 42, height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 17))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Talk to Assistant',
          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
        Text('${widget.elder.name} · ${widget.elder.languageName}',
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ])),
      if (_ttsSpeaking)
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.volume_up_rounded, color: Colors.white, size: 13),
            SizedBox(width: 4),
            Text('Speaking', style: TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ])),
      GestureDetector(
        onTap: () async { await TtsService.stop(); await _greet(); },
        child: Container(width: 40, height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 18))),
    ]),
  );

  // ── Live transcript bar ────────────────────────────────────────────────────
  Widget _transcriptBar() => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.green.withOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.green.withOpacity(0.35))),
    child: Row(children: [
      const Icon(Icons.mic_rounded, color: AppColors.green, size: 16),
      const SizedBox(width: 8),
      Expanded(child: Text(_liveText,
        style: const TextStyle(color: AppColors.textHi,
          fontSize: 14, fontWeight: FontWeight.w500))),
    ]),
  );

  // ── Status / thinking bar ──────────────────────────────────────────────────
  Widget _statusBar() => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.surface1,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (_thinking) ...[
        const SizedBox(width: 14, height: 14,
          child: CircularProgressIndicator(color: AppColors.violetLt, strokeWidth: 2)),
        const SizedBox(width: 10),
      ],
      Text(
        _statusMsg.isNotEmpty ? _statusMsg : '✨ AI is thinking...',
        style: const TextStyle(color: AppColors.textMd,
          fontSize: 13, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _micBar() => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    decoration: BoxDecoration(
      color: AppColors.surface0,
      border: const Border(top: BorderSide(color: AppColors.border)),
      boxShadow: [BoxShadow(
        color: AppColors.teal.withOpacity(0.06),
        blurRadius: 12, offset: const Offset(0, -4))]),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          _ttsSpeaking  ? '🔊 AI is speaking...'
          : _listening  ? '🎙️ Listening — tap ■ to stop & send'
          : _thinking   ? '⏳ Processing...'
          : !_sttReady  ? '⚠️ Microphone not available'
          : '👇 Tap mic to speak',
          style: TextStyle(
            color: _ttsSpeaking ? AppColors.teal
                 : _listening   ? AppColors.green
                 : AppColors.textMd,
            fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          _listening
            ? 'Speak now, tap ■ when done'
            : _ttsSpeaking ? 'Wait for AI to finish'
            : 'Tap once to start, tap again to send',
          style: const TextStyle(
            color: AppColors.textLo, fontSize: 11, fontWeight: FontWeight.w600)),
      ])),
      GestureDetector(
        onTap: _onMicTap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, child) => Transform.scale(
            scale: _listening ? 1.0 + _pulse.value * 0.08 : 1.0,
            child: child),
          child: Container(
            width: 76, height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _ttsSpeaking
                ? const LinearGradient(colors: [Color(0xFF94A3B8), Color(0xFF64748B)])
                : _thinking
                  ? LinearGradient(colors: [AppColors.surface2, AppColors.surface3])
                  : _listening
                    ? AppGradients.green
                    : AppGradients.teal,
              boxShadow: [BoxShadow(
                color: (_listening
                  ? AppColors.green
                  : _ttsSpeaking || _thinking
                    ? Colors.transparent
                    : AppColors.teal).withOpacity(0.4),
                blurRadius: _listening ? 36 : 18,
                spreadRadius: _listening ? 5 : 0)]),
            child: _thinking
              ? const Padding(padding: EdgeInsets.all(22),
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
              : Icon(
                  _listening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: _ttsSpeaking ? Colors.white60 : Colors.white,
                  size: _listening ? 36 : 32)))),
    ]),
  );

  // ── Empty state ────────────────────────────────────────────────────────────
  Widget _emptyState() => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(width: 90, height: 90,
        decoration: BoxDecoration(
          color: AppColors.tealXLight, shape: BoxShape.circle,
          border: Border.all(color: AppColors.borderTeal)),
        child: const Icon(Icons.chat_bubble_outline_rounded,
          color: AppColors.teal, size: 44)),
      const SizedBox(height: 20),
      const Text('Starting conversation...',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Text('Greeting in ${widget.elder.languageName}\nthen tap 🎤 to speak',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMd,
          fontSize: 14, height: 1.65)),
    ]),
  ));

  @override
  void dispose() {
    // Fire-and-forget: summarize this session when elder closes
    _summarizeSession();
    _speech.stop();
    TtsService.stop();
    TtsService.onStart    = null;
    TtsService.onComplete = null;
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Collect full conversation and send for summarization
  void _summarizeSession() {
    if (_messages.isEmpty) return;
    // Build full conversation: elder + AI turns
    final conversation = _messages
        .where((m) => m.intent != 'GREETING' && m.intent != 'ERROR')
        .map((m) => '${m.isElder ? widget.elder.name : "AI"}: ${m.text}')
        .toList();
    if (conversation.isEmpty) return;
    // Fire and forget
    ApiService.summarizeJournalSession(
      elderId:      widget.elder.id,
      messages:     conversation,
      language:     widget.elder.language,
      elderName:    widget.elder.name,
    ).catchError((e) => debugPrint('summarize failed: $e'));
  }
}

// ── Chat bubble ───────────────────────────────────────────────────────────────
class _Bubble extends StatelessWidget {
  final _Msg  msg;
  final Elder elder;
  const _Bubble({required this.msg, required this.elder});

  @override
  Widget build(BuildContext context) {
    final isElder = msg.isElder;
    const ic = {'MUSIC':AppColors.green, 'CALL':AppColors.amber, 'REMINDER':AppColors.teal};
    const il = {'MUSIC':'🎵 Music', 'CALL':'📞 Call', 'REMINDER':'💊 Reminder'};
    final c  = ic[msg.intent] ?? AppColors.violetLt;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:  isElder ? MainAxisAlignment.end   : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isElder) ...[
            Container(width: 34, height: 34,
              decoration: const BoxDecoration(
                gradient: AppGradients.violet, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 17)),
            const SizedBox(width: 8),
          ],
          Flexible(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              gradient: isElder ? AppGradients.teal : null,
              color:    isElder ? null : AppColors.surface0,
              borderRadius: BorderRadius.only(
                topLeft:     const Radius.circular(18),
                topRight:    const Radius.circular(18),
                bottomLeft:  Radius.circular(isElder ? 18 : 4),
                bottomRight: Radius.circular(isElder ? 4  : 18)),
              border: isElder ? null : Border.all(color: c.withOpacity(0.3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!isElder
                  && msg.intent != null
                  && msg.intent != 'JOURNAL'
                  && msg.intent != 'GREETING'
                  && msg.intent != 'ERROR')
                Padding(padding: const EdgeInsets.only(bottom: 7),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: c.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.withOpacity(0.4))),
                    child: Text(il[msg.intent!] ?? msg.intent!,
                      style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w800)))),
              Text(msg.text,
                style: TextStyle(
                  color: isElder ? Colors.white : AppColors.textHi,
                  fontSize: 16, height: 1.55, fontWeight: FontWeight.w500)),
            ]),
          )),
          if (isElder) ...[
            const SizedBox(width: 8),
            Container(width: 34, height: 34,
              decoration: BoxDecoration(
                color: AppColors.surface2, shape: BoxShape.circle,
                border: Border.all(color: AppColors.violetMd)),
              child: Center(child: Text(
                elder.name[0].toUpperCase(),
                style: const TextStyle(color: AppColors.violetLt,
                  fontWeight: FontWeight.w900, fontSize: 14)))),
          ],
        ],
      ),
    );
  }
}
