import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/tts_service.dart';
import '../services/api_service.dart';
import '../services/alarm_service.dart';
import '../widgets/app_theme.dart';

/// MedicineCallScreen
/// ───────────────────
/// Full-screen voice conversation for medicine check.
/// Opened by Flutter when elder taps Accept on MedicineCallActivity.
///
/// Flow:
///   1. Screen opens → stops ringtone
///   2. Auto-speaks: "Prakashजी, Paracetamol लेने का समय है। क्या आपने ली?"
///   3. Mic auto-opens
///   4. Elder says YES → log taken → congrats message → close
///   5. Elder says NO  → log missed → "I'll remind in 10 min" → 
///      AlarmService.scheduleRetry(10 min) → close
///   6. No response in 30s → treated as NO
///   7. Manual YES/NO buttons as fallback (always visible)

class MedicineCallScreen extends StatefulWidget {
  final Map<String, dynamic> payload;

  const MedicineCallScreen({super.key, required this.payload});

  static MedicineCallScreen fromJson(String json) =>
      MedicineCallScreen(payload: jsonDecode(json) as Map<String, dynamic>);

  @override
  State<MedicineCallScreen> createState() => _MedicineCallScreenState();
}

class _MedicineCallScreenState extends State<MedicineCallScreen>
    with TickerProviderStateMixin {

  final stt.SpeechToText _speech = stt.SpeechToText();
  late AnimationController _pulse;
  late AnimationController _ring;

  bool   _listening   = false;
  bool   _done        = false;
  bool   _takenResult = false;
  String _liveText    = '';
  String _statusText  = '';
  Timer? _timeout;

  // ── Payload fields ────────────────────────────────────────────────────────
  int    get _reminderId   => widget.payload['reminder_id']   as int? ?? 0;
  int    get _elderId      => widget.payload['elder_id']       as int? ?? 0;
  String get _elderName    => widget.payload['elder_name']     as String? ?? '';
  String get _language     => widget.payload['elder_language'] as String? ?? 'hi';
  String get _medicineName => widget.payload['medicine_name']  as String? ?? 'Medicine';
  int    get _caregiverId  => widget.payload['caregiver_id']   as int? ?? 0;

  // ── TTS locale ────────────────────────────────────────────────────────────
  String get _ttsLocale {
    const m = {
      'hi':'hi-IN','en':'en-IN','mr':'mr-IN',
      'gu':'gu-IN','ta':'ta-IN','te':'te-IN','bn':'bn-IN'
    };
    return m[_language] ?? 'hi-IN';
  }

  // ── STT locale ────────────────────────────────────────────────────────────
  String get _sttLocale {
    const m = {
      'hi':'hi-IN','en':'en-IN','mr':'mr-IN',
      'gu':'gu-IN','ta':'ta-IN','te':'te-IN','bn':'bn-IN'
    };
    return m[_language] ?? 'hi-IN';
  }

  // ── Language strings ──────────────────────────────────────────────────────
  String get _question {
    final n = _elderName;
    final med = _medicineName;
    switch (_language) {
      case 'hi': return '$n जी, $med लेने का समय हो गया है। क्या आपने दवाई ली?';
      case 'mr': return '$n, $med घेण्याची वेळ झाली. तुम्ही औषध घेतले का?';
      case 'gu': return '$n, $med લેવાનો સમય થઈ ગયો. શું તમે દવા લીધી?';
      case 'ta': return '$n, $med எடுக்கும் நேரம் வந்தது. மருந்து சாப்பிட்டீர்களா?';
      case 'te': return '$n, $med తీసుకునే సమయం వచ్చింది. మందు తీసుకున్నారా?';
      case 'bn': return '$n, $med খাওয়ার সময় হয়েছে। আপনি ওষুধ খেয়েছেন?';
      default:   return '$n, it\'s time for $med. Have you taken it?';
    }
  }

  String get _sayYesOrNo {
    switch (_language) {
      case 'hi': return '"हाँ" या "नहीं" बोलिए';
      case 'mr': return '"हो" किंवा "नाही" म्हणा';
      case 'gu': return '"હા" અથવા "ના" બોલો';
      case 'ta': return '"ஆமா" அல்லது "இல்லை" சொல்லுங்கள்';
      case 'te': return '"అవును" లేదా "లేదు" చెప్పండి';
      case 'bn': return '"হ্যাঁ" বা "না" বলুন';
      default:   return 'Say "yes" or "no"';
    }
  }

  String get _takenMessage {
    final n = _elderName;
    switch (_language) {
      case 'hi': return 'शाबाश $n जी! दवाई लेने के लिए बहुत अच्छे। अपना ख्याल रखें!';
      case 'mr': return 'शाबास $n! औषध घेतल्याबद्दल खूप छान. काळजी घ्या!';
      case 'gu': return 'ઘણું સારું $n! દવા લીધા બદ્દલ ઘણા ઘણા અભિનંદન. ખ્યાલ રાખો!';
      case 'ta': return 'மிகவும் நல்லது $n! மருந்து சாப்பிட்டதற்கு நன்றி!';
      case 'te': return 'చాలా మంచిది $n! మందు తీసుకున్నందుకు అభినందనలు!';
      case 'bn': return 'খুব ভালো $n! ওষুধ খেয়েছেন বলে ধন্যবাদ!';
      default:   return 'Well done $n! Great job taking your medicine. Stay healthy!';
    }
  }

  String get _missedMessage {
    final n = _elderName;
    switch (_language) {
      case 'hi': return 'ठीक है $n जी। मैं 10 मिनट बाद फिर याद दिलाऊंगी। दवाई पास रखिए।';
      case 'mr': return 'ठीक आहे $n. मी 10 मिनिटांनी पुन्हा आठवण करून देईन. औषध जवळ ठेवा.';
      case 'gu': return 'ઠીક છે $n. 10 મિનિટ પછી ફરીથી યાદ કરાવીશ. દવા પાસે રાખો.';
      case 'ta': return 'சரி $n. 10 நிமிடத்தில் மீண்டும் நினைவூட்டுவேன். மருந்தை அருகில் வையுங்கள்.';
      case 'te': return 'సరే $n. 10 నిమిషాల్లో మళ్ళీ గుర్తు చేస్తాను. మందు దగ్గర ఉంచుకోండి.';
      case 'bn': return 'ঠিক আছে $n। 10 মিনিট পরে আবার মনে করিয়ে দেব। ওষুধ কাছে রাখুন।';
      default:   return 'Okay $n. I\'ll remind you again in 10 minutes. Please keep your medicine nearby.';
    }
  }

  // ── YES / NO word detection ───────────────────────────────────────────────
  bool _isYes(String text) {
    final t = text.toLowerCase();
    const yesWords = [
      'हाँ','हां','हा','han','haan','ji haan','yes','yeah','yep','ok','okay',
      'ली','li','liya','kha liya','khaya','took','taken','already','done',
      'हो','ho','ho ji','aamaa','avunu','ஆமா','అవును','হ্যাঁ','ha ji',
      'good','fine','sure','ले ली','le li',
    ];
    return yesWords.any((w) => t.contains(w));
  }

  bool _isNo(String text) {
    final t = text.toLowerCase();
    const noWords = [
      'नहीं','nahin','nahi','no','naa','na','nai','nope',
      'नाही','nahim','illai','ledu','না','not yet','abhi nahi',
      'abhi','bhul','bhool','bhul gaya','forgot',
      'இல்லை','లేదు','না','ਨਹੀਂ',
    ];
    return noWords.any((w) => t.contains(w));
  }

  // ── Init ──────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _ring  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1400))..repeat();

    TtsService.onStart    = () {};
    TtsService.onComplete = () {};

    // Stop the native ringtone first
    AlarmService.stopRingtone();

    // Start voice interaction after short delay
    Future.delayed(const Duration(milliseconds: 800), _startConversation);
  }

  // ── Start voice conversation ───────────────────────────────────────────────
  Future<void> _startConversation() async {
    if (!mounted) return;

    // Request mic permission
    await Permission.microphone.request();

    // Init STT
    await _speech.initialize(
      onError: (e) {
        debugPrint('STT error: ${e.errorMsg}');
        if (mounted) setState(() { _listening = false; });
      },
      onStatus: (s) {
        debugPrint('STT status: $s');
        if (!mounted) return;
        if (s == 'done' || s == 'notListening') {
          final captured = _liveText.trim();
          setState(() => _listening = false);
          if (captured.length > 2) {
            _processResponse(captured);
          }
        }
      },
    );

    // Speak the question
    setState(() => _statusText = _question);
    await TtsService.speak(_question, locale: _ttsLocale);
    await TtsService.waitUntilDone();
    if (!mounted || _done) return;

    // Tell elder to say yes or no
    await TtsService.speak(_sayYesOrNo, locale: _ttsLocale);
    await TtsService.waitUntilDone();
    if (!mounted || _done) return;

    // Auto-start listening
    await _startListening();

    // 35 second timeout → treat as no response
    _timeout = Timer(const Duration(seconds: 35), () {
      if (!_done && mounted) {
        debugPrint('⏰ No response in 35s → treating as missed');
        _handleMissed();
      }
    });
  }

  Future<void> _startListening() async {
    if (!mounted || _done) return;
    setState(() { _liveText = ''; _listening = true; });
    await _speech.listen(
      onResult: (r) {
        if (mounted) setState(() => _liveText = r.recognizedWords);
      },
      localeId:      _sttLocale,
      listenFor:     const Duration(seconds: 30),
      pauseFor:      const Duration(seconds: 4),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError:  false,
        listenMode:     stt.ListenMode.dictation,
      ),
    );
  }

  void _stopAndProcess() {
    _speech.stop();
    setState(() => _listening = false);
    final cap = _liveText.trim();
    if (cap.length > 2) _processResponse(cap);
  }

  // ── Process what elder said ────────────────────────────────────────────────
  void _processResponse(String text) {
    if (_done) return;
    _timeout?.cancel();
    debugPrint('🎙️ Elder said: "$text"');

    if (_isYes(text)) {
      _handleTaken();
    } else if (_isNo(text)) {
      _handleMissed();
    } else {
      // Unclear — ask once more
      _speech.stop();
      setState(() { _listening = false; _liveText = ''; });
      TtsService.speak(_sayYesOrNo, locale: _ttsLocale).then((_) async {
        await TtsService.waitUntilDone();
        if (mounted && !_done) {
          await _startListening();
          _timeout = Timer(const Duration(seconds: 25), () {
            if (!_done && mounted) _handleMissed();
          });
        }
      });
    }
  }

  // ── TAKEN ─────────────────────────────────────────────────────────────────
  Future<void> _handleTaken() async {
    if (_done) return;
    _timeout?.cancel();
    _speech.stop();
    setState(() { _done = true; _takenResult = true; _listening = false;
                  _statusText = _takenMessage; });

    // Log to backend
    try {
      await ApiService.logAdherence(_elderId, _reminderId, 'taken');
    } catch (e) { debugPrint('logAdherence failed: $e'); }

    // Speak congratulations
    await TtsService.speak(_takenMessage, locale: _ttsLocale);
    await TtsService.waitUntilDone();

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) Navigator.of(context).pop();
  }

  // ── MISSED → retry in 10 min ──────────────────────────────────────────────
  Future<void> _handleMissed() async {
    if (_done) return;
    _timeout?.cancel();
    _speech.stop();
    setState(() { _done = true; _takenResult = false; _listening = false;
                  _statusText = _missedMessage; });

    // Log to backend
    try {
      await ApiService.logAdherence(_elderId, _reminderId, 'missed');
    } catch (e) { debugPrint('logAdherence failed: $e'); }

    // Speak missed message
    await TtsService.speak(_missedMessage, locale: _ttsLocale);
    await TtsService.waitUntilDone();

    // Schedule retry alarm in 10 minutes
    try {
      await AlarmService.scheduleRetry(
        reminderId:    _reminderId,
        medicineName:  _medicineName,
        elderName:     _elderName,
        elderLanguage: _language,
        elderId:       _elderId,
        delayMinutes:  10,
      );
      debugPrint('⏰ Retry alarm scheduled in 10 min');
    } catch (e) { debugPrint('scheduleRetry failed: $e'); }

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) Navigator.of(context).pop();
  }

  // ── Build UI ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // prevent back button
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0B1A),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0A0714), Color(0xFF1C0840), Color(0xFF0A0714)],
              begin: Alignment.topCenter,
              end:   Alignment.bottomCenter)),
          child: SafeArea(child: _done ? _doneUI() : _activeUI()),
        ),
      ),
    );
  }

  // ── Active UI ─────────────────────────────────────────────────────────────
  Widget _activeUI() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [

      // Pulsing medicine icon
      AnimatedBuilder(
        animation: _ring,
        builder: (_, __) => Stack(alignment: Alignment.center, children: [
          Container(
            width:  160 + _ring.value * 30,
            height: 160 + _ring.value * 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF7B2FBE).withOpacity(0.06 * (1 - _ring.value)))),
          Container(width: 120, height: 120,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0xFF9B4DCA), Color(0xFF5B1A9E)])),
            child: const Center(
              child: Text('💊', style: TextStyle(fontSize: 56)))),
        ]),
      ),
      const SizedBox(height: 24),

      // Medicine name
      Text(_medicineName,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white,
          fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),

      // Elder name
      Text(_elderName,
        style: const TextStyle(color: Color(0xFF9C94C0),
          fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 28),

      // Question / status
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1638),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF3D2F6B))),
        child: Text(_statusText.isEmpty ? _question : _statusText,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white,
            fontSize: 19, height: 1.6, fontWeight: FontWeight.w600))),
      const SizedBox(height: 20),

      // Live transcript
      if (_liveText.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0F3D1F),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.4))),
          child: Row(children: [
            const Icon(Icons.mic_rounded, color: Color(0xFF22C55E), size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(_liveText,
              style: const TextStyle(color: Colors.white,
                fontSize: 16, fontWeight: FontWeight.w600))),
          ])),
      const SizedBox(height: 24),

      // Mic button
      GestureDetector(
        onTap: _listening ? _stopAndProcess : _startListening,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, child) => Transform.scale(
            scale: _listening ? 1.0 + _pulse.value * 0.08 : 1.0,
            child: child),
          child: Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: _listening
                  ? [const Color(0xFF22C55E), const Color(0xFF15803D)]
                  : [const Color(0xFFE8A020), const Color(0xFFB57A10)]),
              boxShadow: [BoxShadow(
                color: (_listening
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFE8A020)).withOpacity(0.55),
                blurRadius: _listening ? 36 : 20,
                spreadRadius: _listening ? 6 : 0)]),
            child: Icon(
              _listening ? Icons.stop_rounded : Icons.mic_rounded,
              color: Colors.white, size: _listening ? 38 : 34)))),
      const SizedBox(height: 10),
      Text(_listening ? 'Tap ■ to send' : 'Tap to speak',
        style: const TextStyle(color: Color(0xFF6B6080),
          fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 28),

      // Manual yes/no buttons — always visible
      Row(children: [
        Expanded(child: GestureDetector(
          onTap: _handleTaken,
          child: Container(height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF22C55E), Color(0xFF15803D)]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(
                color: const Color(0xFF22C55E).withOpacity(0.4),
                blurRadius: 14, offset: const Offset(0, 6))]),
            child: const Center(child: Text('✅  Yes, taken',
              style: TextStyle(color: Colors.white,
                fontSize: 17, fontWeight: FontWeight.w800)))))),
        const SizedBox(width: 12),
        Expanded(child: GestureDetector(
          onTap: _handleMissed,
          child: Container(height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF1C1638),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFE53935).withOpacity(0.5))),
            child: const Center(child: Text('❌  Not yet',
              style: TextStyle(color: Color(0xFFE53935),
                fontSize: 17, fontWeight: FontWeight.w800)))))),
      ]),
    ]),
  );

  // ── Done UI ───────────────────────────────────────────────────────────────
  Widget _doneUI() => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(_takenResult ? '✅' : '⏰',
        style: const TextStyle(fontSize: 80)),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1638),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF3D2F6B))),
        child: Text(_statusText,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white,
            fontSize: 19, height: 1.65, fontWeight: FontWeight.w600))),
    ]),
  ));

  @override
  void dispose() {
    _speech.stop();
    TtsService.stop();
    TtsService.onStart    = null;
    TtsService.onComplete = null;
    _pulse.dispose();
    _ring.dispose();
    _timeout?.cancel();
    super.dispose();
  }
}
