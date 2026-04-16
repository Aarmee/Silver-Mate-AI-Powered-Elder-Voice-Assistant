// lib/screens/reminder_call_screen.dart
//
// ╔═══════════════════════════════════════════════════════════╗
// ║  STATE MACHINE (never skips states):                     ║
// ║  ringing ──[Accept]──► speaking ──[TTS done]──► buttons  ║
// ║  ringing ──[Decline]──► (log missed) ──► pop             ║
// ║  buttons ──[Taken]────► (log + TTS thanks) ──► pop       ║
// ║  buttons ──[Not yet]──► (log + TTS remind) ──► pop       ║
// ╚═══════════════════════════════════════════════════════════╝
//
// Data comes from CONSTRUCTOR ARGS — zero MethodChannel dependency.
// Launch this screen from anywhere with:
//   Navigator.push(context, MaterialPageRoute(
//     builder: (_) => ReminderCallScreen(
//       medicineName: 'Metformin', elderName: 'Ramu', elderId: 1,
//       reminderId: 2, time: '08:00', lang: 'gu')));

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/alarm_service.dart';
import '../services/tts_service.dart';

// ── State enum — order matters, never set backwards ───────────────────────────
enum _CS { ringing, speaking, buttons, processing }

class ReminderCallScreen extends StatefulWidget {
  final String medicineName;
  final String elderName;
  final int    elderId;
  final int    reminderId;
  final String time;
  final String lang;

  const ReminderCallScreen({
    super.key,
    required this.medicineName,
    required this.elderName,
    required this.elderId,
    required this.reminderId,
    required this.time,
    required this.lang,
  });

  @override
  State<ReminderCallScreen> createState() => _ReminderCallScreenState();
}

class _ReminderCallScreenState extends State<ReminderCallScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _pulse;
  _CS _s = _CS.ringing;   // always starts at ringing

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    // Clear pending payload immediately so app doesn't re-open this screen
    SharedPreferences.getInstance().then((p) =>
        p.remove('flutter.pending_alarm_payload'));
    _startRinging();
  }

  // ── Start ringtone + vibration ────────────────────────────────────────────
  Future<void> _startRinging() async {
    // Only play ringtone if native isn't already playing one
    // (native AlarmReceiver already plays it when app was closed)
    try {
      await const MethodChannel('com.example.silvermate_app/alarm')
          .invokeMethod('playRingtoneIfNotPlaying');
    } catch (_) {
      // Fallback: try to play anyway
      try {
        await const MethodChannel('com.example.silvermate_app/alarm')
            .invokeMethod('playRingtone');
      } catch (_) {}
    }
    _vibrate();
  }

  Future<void> _stopRinging() async {
    try {
      await AlarmService.stopRingtone();
    } catch (_) {}
  }

  // ── Vibrate pattern ───────────────────────────────────────────────────────
  Future<void> _vibrate() async {
    for (int i = 0; i < 8; i++) {
      try { HapticFeedback.heavyImpact(); } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted || _s != _CS.ringing) return;
    }
  }

  // ── ACCEPT → speak question → show buttons ────────────────────────────────
  Future<void> _accept() async {
    if (_s != _CS.ringing) return;
    await _stopRinging();
    setState(() => _s = _CS.speaking);

    // Question in elder's language
    await TtsService.speak(
      _question, locale: _locale,
    );
    if (!mounted) return;

    // Button hint in elder's language
    await TtsService.speak(
      _hint, locale: _locale,
    );
    if (!mounted) return;

    setState(() => _s = _CS.buttons);       // ONLY now show buttons
  }

  // ── DECLINE ───────────────────────────────────────────────────────────────
  Future<void> _decline() async {
    if (_s != _CS.ringing) return;
    await _stopRinging();
    try {
      await ApiService.logMissed(
        elderId: widget.elderId, reminderId: widget.reminderId);
    } catch (_) {}
    await _close();
  }

  // ── TAKEN ─────────────────────────────────────────────────────────────────
  Future<void> _taken() async {
    if (_s != _CS.buttons) return;
    
    print('✅ Elder confirmed medicine taken');
    setState(() => _s = _CS.processing);
    
    // Save log first, then close
    try {
      await ApiService.logTaken(
        elderId: widget.elderId, 
        reminderId: widget.reminderId
      );
      print('✅ Log saved successfully');
    } catch (e) {
      print('❌ Failed to save log: $e');
      // Still close even if save fails
    }
    
    await _close();
  }

  // ── NOT YET ───────────────────────────────────────────────────────────────
  Future<void> _notYet() async {
    if (_s != _CS.buttons) return;
    setState(() => _s = _CS.processing);

    try {
      await ApiService.logMissed(
          elderId: widget.elderId, reminderId: widget.reminderId);
    } catch (e) {
      debugPrint('❌ logMissed failed: $e');
    }

    // Schedule retry in 10 minutes
    try {
      await AlarmService.scheduleRetry(
        reminderId:    widget.reminderId,
        medicineName:  widget.medicineName,
        elderName:     widget.elderName,
        elderLanguage: widget.lang,
        elderId:       widget.elderId,
        delayMinutes:  10,
      );
      debugPrint('⏰ Retry alarm scheduled in 10 min');
    } catch (e) {
      debugPrint('❌ scheduleRetry failed: $e');
    }

    await _close();
  }

  // ── HEAR AGAIN ────────────────────────────────────────────────────────────
  Future<void> _hearAgain() async {
    if (_s != _CS.buttons) return;
    setState(() => _s = _CS.speaking);
    await TtsService.speak(_question, locale: _locale);
    if (!mounted) return;
    setState(() => _s = _CS.buttons);
  }

  Future<void> _close() async {
    // Clear pending payload so app doesn't re-open this screen on resume
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('flutter.pending_alarm_payload');
    } catch (_) {}

    // Cancel notification and stop ringtone
    try {
      await const MethodChannel('com.example.silvermate_app/alarm')
          .invokeMethod('cancelAlarmNotification');
    } catch (_) {}

    if (mounted) Navigator.of(context).pop();
  }

  // ── Localized strings ─────────────────────────────────────────────────────
  String get _locale {
    const m = {
      'hi':'hi-IN','en':'en-IN','mr':'mr-IN',
      'gu':'gu-IN','ta':'ta-IN','te':'te-IN','bn':'bn-IN',
    };
    return m[widget.lang] ?? 'en-IN';
  }

  String _pick(Map<String, String> map) =>
      map[widget.lang] ?? map['en']!;

  String get _question => _pick({
    'en': 'Hello ${widget.elderName}. It is time to take your ${widget.medicineName}. Have you taken it?',
    'hi': 'नमस्ते ${widget.elderName}। ${widget.medicineName} लेने का समय है। क्या आपने ली?',
    'gu': 'નમસ્તે ${widget.elderName}. ${widget.medicineName} લેવાનો સમય થઈ ગયો. શું તમે લીધી?',
    'mr': 'नमस्कार ${widget.elderName}. ${widget.medicineName} घेण्याची वेळ झाली. तुम्ही घेतली का?',
    'ta': 'வணக்கம் ${widget.elderName}. ${widget.medicineName} எடுக்கும் நேரம். நீங்கள் எடுத்தீர்களா?',
    'te': 'నమస్కారం ${widget.elderName}. ${widget.medicineName} తీసుకునే సమయం. మీరు తీసుకున్నారా?',
    'bn': 'নমস্কার ${widget.elderName}. ${widget.medicineName} নেওয়ার সময় হয়েছে। আপনি কি নিয়েছেন?',
  });

  String get _hint => _pick({
    'en': 'Press the green button if you took it. Press orange if not yet.',
    'hi': 'ली हो तो हरा बटन दबाएं। नहीं ली तो नारंगी।',
    'gu': 'લીધી હોય તો લીલું બટન. ન લીધી હોય તો નારંગી.',
    'mr': 'घेतली असल्यास हिरवे बटन. नाहीतर नारिंगी बटन.',
    'ta': 'எடுத்தால் பச்சை. இல்லையெனில் ஆரஞ்சு.',
    'te': 'తీసుకుంటే ఆకుపచ్చ బటన్. లేకపోతే నారింజ.',
    'bn': 'নিলে সবুজ বোতাম চাপুন। না নিলে কমলা।',
  });

  String get _thanksTaken => _pick({
    'en': 'Great job! Thank you for taking your medicine.',
    'hi': 'बहुत अच्छा! दवाई लेने के लिए धन्यवाद।',
    'gu': 'ખૂબ સારું! દવા લેવા માટે આભાર.',
    'mr': 'खूप छान! औषध घेतल्याबद्दल धन्यवाद.',
    'ta': 'மிகவும் நன்று! மருந்து எடுத்தமைக்கு நன்றி.',
    'te': 'చాలా బాగుంది! మందు తీసుకున్నందుకు ధన్యవాదాలు.',
    'bn': 'খুব ভালো! ওষুধ নেওয়ার জন্য ধন্যবাদ।',
  });

  String get _thanksNotYet => _pick({
    'en': 'Okay. Please remember to take your medicine soon.',
    'hi': 'ठीक है। कृपया जल्दी दवाई लें।',
    'gu': 'ઠીક છે. કૃપા કરીને જલ્દી દવા લો.',
    'mr': 'ठीक आहे. कृपया लवकरच औषध घ्या.',
    'ta': 'சரி. தயவுசெய்து விரைவில் மருந்து எடுங்கள்.',
    'te': 'సరే. దయచేసి త్వరలో మందు తీసుకోండి.',
    'bn': 'ঠিক আছে। দয়া করে শীঘ্রই ওষুধ নিন।',
  });

  String get _takenLabel => _pick({
    'en':'Yes, I took it', 'hi':'हाँ, ली है',
    'gu':'હા, લીધી', 'mr':'हो, घेतली',
    'ta':'ஆம், எடுத்தேன்', 'te':'అవును, తీసుకున్నాను', 'bn':'হ্যাঁ, নিয়েছি',
  });

  String get _notYetLabel => _pick({
    'en':'Not yet taken', 'hi':'अभी नहीं ली',
    'gu':'હજુ નથી', 'mr':'अजून नाही',
    'ta':'இன்னும் இல்லை', 'te':'ఇంకా తీసుకోలేదు', 'bn':'এখনো নিইনি',
  });

  // ── BUILD ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,   // don't allow back swipe to dismiss
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0524),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: _buildCurrentState(),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentState() {
    switch (_s) {
      case _CS.ringing:    return _buildRinging();
      case _CS.speaking:   return _buildSpeaking();
      case _CS.buttons:    return _buildButtons();
      case _CS.processing: return _buildProcessing();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // RINGING
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildRinging() {
    return Column(
      key: const ValueKey('ringing'),
      children: [
        const Spacer(),

        // Animated rings
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) {
            final v = _pulse.value;
            return Stack(alignment: Alignment.center, children: [
              // Outermost ring
              Container(
                width: 220, height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF7C3AED).withOpacity(0.04 + v * 0.10),
                ),
              ),
              // Middle ring
              Container(
                width: 178, height: 178,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF7C3AED).withOpacity(0.08 + v * 0.14),
                ),
              ),
              // Avatar
              CircleAvatar(
                radius: 70,
                backgroundColor: const Color(0xFF7C3AED),
                child: Text(
                  widget.elderName.isNotEmpty
                      ? widget.elderName[0].toUpperCase() : '💊',
                  style: const TextStyle(color: Colors.white,
                    fontSize: 58, fontWeight: FontWeight.bold),
                ),
              ),
            ]);
          },
        ),

        const SizedBox(height: 28),

        const Text('MEDICINE REMINDER',
          style: TextStyle(color: Color(0xFFB57BFF), fontSize: 11,
            letterSpacing: 2.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(widget.medicineName,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white,
              fontSize: 30, fontWeight: FontWeight.bold)),
        ),

        if (widget.time.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.schedule_rounded,
              color: Color(0xFFB57BFF), size: 18),
            const SizedBox(width: 6),
            Text(widget.time, style: const TextStyle(
              color: Color(0xFFB57BFF), fontSize: 18,
              fontWeight: FontWeight.w600)),
          ]),
        ],

        const Spacer(),

        // Ringing pulse text
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, child) => Opacity(
            opacity: 0.35 + _pulse.value * 0.65, child: child),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.phone_in_talk_rounded,
              color: Color(0xFFB57BFF), size: 18),
            const SizedBox(width: 8),
            const Text('Ringing...', style: TextStyle(
              color: Color(0xFFB57BFF), fontSize: 15)),
          ]),
        ),

        const SizedBox(height: 44),

        // Accept / Decline buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 64),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RoundBtn(icon: Icons.call_end_rounded,
                label: 'Decline', color: const Color(0xFFEF4444),
                onTap: _decline),
              _RoundBtn(icon: Icons.call_rounded,
                label: 'Accept',  color: const Color(0xFF10B981),
                onTap: _accept),
            ],
          ),
        ),
        const SizedBox(height: 52),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SPEAKING (TTS playing)
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSpeaking() {
    return Center(
      key: const ValueKey('speaking'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) => Opacity(
              opacity: 0.3 + _pulse.value * 0.7, child: child),
            child: const Icon(Icons.volume_up_rounded,
              color: Color(0xFFB57BFF), size: 110),
          ),
          const SizedBox(height: 28),
          const Text('Please listen...',
            style: TextStyle(color: Colors.white,
              fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Text(widget.medicineName,
            style: const TextStyle(
              color: Color(0xFFB57BFF), fontSize: 17)),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUTTONS (after TTS finishes)
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildButtons() {
    return Padding(
      key: const ValueKey('buttons'),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      child: Column(
        children: [
          // Header
          CircleAvatar(
            radius: 44,
            backgroundColor: const Color(0xFF7C3AED),
            child: Text(
              widget.elderName.isNotEmpty
                  ? widget.elderName[0].toUpperCase() : '💊',
              style: const TextStyle(color: Colors.white,
                fontSize: 36, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Text(widget.medicineName,
            style: const TextStyle(color: Color(0xFFB57BFF),
              fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            _pick({
              'en':'Did you take your medicine?',
              'hi':'क्या आपने दवाई ली?',
              'gu':'શું તમે દવા લીધી?',
              'mr':'तुम्ही औषध घेतले का?',
              'ta':'மருந்து எடுத்தீர்களா?',
              'te':'మందు తీసుకున్నారా?',
              'bn':'আপনি কি ওষুধ নিয়েছেন?',
            }),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white,
              fontSize: 20, fontWeight: FontWeight.w700),
          ),

          const Spacer(),

          // ── YES (green) ──────────────────────────────────────────────────
          _BigBtn(
            label: _takenLabel,
            icon: Icons.check_circle_rounded,
            color: const Color(0xFF059669),
            onTap: _taken,
          ),
          const SizedBox(height: 14),

          // ── NOT YET (orange) ─────────────────────────────────────────────
          _BigBtn(
            label: _notYetLabel,
            icon: Icons.schedule_rounded,
            color: const Color(0xFFD97706),
            onTap: _notYet,
          ),

          const SizedBox(height: 16),

          // Hear again link
          TextButton.icon(
            onPressed: _hearAgain,
            icon: const Icon(Icons.replay_rounded,
              color: Color(0xFFB57BFF), size: 16),
            label: const Text('Hear question again',
              style: TextStyle(color: Color(0xFFB57BFF), fontSize: 13)),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PROCESSING
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildProcessing() {
    return Center(
      key: const ValueKey('processing'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          CircularProgressIndicator(
            color: Color(0xFF10B981), strokeWidth: 3),
          SizedBox(height: 18),
          Text('Saving...', style: TextStyle(
            color: Colors.white70, fontSize: 15)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _stopRinging();
    _pulse.dispose();
    super.dispose();
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────────────

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;
  const _RoundBtn({
    required this.icon, required this.label,
    required this.color, required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Column(children: [
    GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78, height: 78,
        decoration: BoxDecoration(
          shape: BoxShape.circle, color: color,
          boxShadow: [BoxShadow(
            color: color.withOpacity(0.55),
            blurRadius: 22, spreadRadius: 2)]),
        child: Icon(icon, color: Colors.white, size: 38),
      ),
    ),
    const SizedBox(height: 8),
    Text(label, style: const TextStyle(
      color: Colors.white70, fontSize: 13)),
  ]);
}

class _BigBtn extends StatelessWidget {
  final String   label;
  final IconData icon;
  final Color    color;
  final VoidCallback onTap;
  const _BigBtn({
    required this.label, required this.icon,
    required this.color, required this.onTap,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity, height: 114,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        shadowColor: color.withOpacity(0.6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 46),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(
            fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}