import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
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

  bool          _sttReady   = false;
  bool          _listening  = false;
  bool          _saving     = false;
  bool          _initDone   = false;
  String        _spokenText = '';
  JournalEntry? _entry;
  String?       _error;
  String?       _permError;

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
    final status = await Permission.microphone.request();
    if (status.isDenied || status.isPermanentlyDenied) {
      setState(() {
        _permError = status.isPermanentlyDenied
            ? 'Microphone permanently denied.\nGo to Settings → Apps → Silver-Mate → Permissions → Enable Microphone.'
            : 'Microphone permission denied. Please allow it.';
        _initDone = true;
      });
      return;
    }
    final available = await _stt.initialize(
      onError: (e) {
        print('❌ STT Error: ${e.errorMsg}');
        setState(() {
          _listening = false;
          _error = 'Speech error: ${e.errorMsg}';
        });
      },
      onStatus: (s) {
        print('🎤 STT Status: $s (listening: $_listening, text: "${_spokenText.substring(0, _spokenText.length > 20 ? 20 : _spokenText.length)}...")');
        if ((s == 'done' || s == 'notListening') && _listening) {
          setState(() => _listening = false);
          if (_spokenText.trim().isNotEmpty) {
            print('💾 Triggering save journal...');
            _saveJournal();
          } else {
            print('⚠️ No text to save');
          }
        }
      },
    );
    setState(() { _sttReady = available; _initDone = true; });
  }

  Future<void> _speakGreeting() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final greeting = _getGreeting();
    await TtsService.speak(greeting, locale: widget.elder.ttsLocale);
  }

  String _getGreeting() {
    final name = widget.elder.name;
    switch (widget.elder.language) {
      case 'hi':
        return 'नमस्ते $name। आज आप कैसा महसूस कर रहे हैं? माइक्रोफोन दबाएं और अपने विचार साझा करें।';
      case 'mr':
        return 'नमस्कार $name। आज तुम्हाला कसे वाटते? मायक्रोफोन दाबा आणि तुमचे विचार सामायिक करा।';
      case 'gu':
        return 'નમસ્તે $name। આજે તમે કેવું અનુભવો છો? માઇક્રોફોન દબાવો અને તમારા વિચારો શેર કરો।';
      case 'ta':
        return 'வணக்கம் $name। இன்று நீங்கள் எப்படி உணர்கிறீர்கள்? மைக்ரோஃபோனை அழுத்தி உங்கள் எண்ணங்களைப் பகிரவும்।';
      case 'te':
        return 'నమస్కారం $name। ఈరోజు మీరు ఎలా అనుభూతి చెందుతున్నారు? మైక్రోఫోన్ నొక్కండి మరియు మీ ఆలోచనలను పంచుకోండి।';
      case 'bn':
        return 'নমস্কার $name। আজ আপনি কেমন অনুভব করছেন? মাইক্রোফোন টিপুন এবং আপনার চিন্তা শেয়ার করুন।';
      default:
        return 'Hello $name. How are you feeling today? Press the microphone and share your thoughts.';
    }
  }

  Future<void> _toggleListening() async {
    if (_saving) return;
    if (!_sttReady) { await _initSpeech(); return; }

    if (_listening) {
      print('🛑 Stopping listening...');
      await _stt.stop();
      setState(() => _listening = false);
      if (_spokenText.trim().isNotEmpty) {
        print('💾 Text captured, saving journal...');
        await _saveJournal();
      } else {
        print('⚠️ No text captured');
      }
    } else {
      print('🎤 Starting to listen...');
      setState(() { _spokenText = ''; _entry = null; _error = null; });
      final started = await _stt.listen(
        onResult: (r) {
          print('📝 Recognized: "${r.recognizedWords}"');
          setState(() => _spokenText = r.recognizedWords);
        },
        listenFor: const Duration(seconds: 120),
        pauseFor:  const Duration(seconds: 5),
        localeId:  widget.elder.language == 'hi' ? 'hi_IN' : 'en_IN',
      );
      print('🎤 Listen started: ${started ?? false}');
      setState(() => _listening = started ?? false);  // Handle null case
    }
  }

  Future<void> _saveJournal() async {
    if (_spokenText.trim().isEmpty) return;
    setState(() => _saving = true);
    
    print('📝 Saving journal: "${_spokenText.trim()}"');
    
    try {
      final entry = await ApiService.saveJournal(
          widget.elder.id,
          _spokenText.trim(),
          language: widget.elder.language,  // Pass elder's language
      );
      
      print('✅ Journal saved!');
      print('   Mood: ${entry.moodLabel}');
      print('   AI Summary: ${entry.aiSummary}');
      
      setState(() => _entry = entry);

      // ── Speak the actual AI response aloud ──────────────────────────────
      // Build a full spoken reply from mood + AI summary
      final mood = entry.moodLabel ?? 'neutral';
      final summary = entry.aiSummary?.isNotEmpty == true
          ? entry.aiSummary!
          : _defaultReply(mood);

      print('🔊 Speaking reply: "I understand. $summary"');
      
      await TtsService.speak(
        'I understand. $summary',
        locale: widget.elder.ttsLocale,
      );
      
      print('✅ TTS completed');
    } catch (e) {
      print('❌ Error saving journal: $e');
      setState(() => _error = 'Could not save. Check your connection.\n$e');
    } finally {
      setState(() => _saving = false);
    }
  }

  String _defaultReply(String mood) {
    final lang = widget.elder.language;
    
    if (lang == 'hi') {
      switch (mood) {
        case 'happy':
          return 'आप आज खुश लग रहे हैं। यह बहुत अच्छा है! मुस्कुराते रहें।';
        case 'sad':
          return 'मुझे खेद है कि आप उदास महसूस कर रहे हैं। आपका परिवार आपसे बहुत प्यार करता है। क्या मैं किसी को फोन करूं?';
        case 'anxious':
          return 'मैं समझता हूं कि आप थोड़ा चिंतित महसूस कर रहे हैं। कृपया गहरी सांस लें। आप अकेले नहीं हैं।';
        default:
          return 'मेरे साथ साझा करने के लिए धन्यवाद। आपका संदेश आपके देखभालकर्ता के लिए सहेजा गया है।';
      }
    } else if (lang == 'mr') {
      switch (mood) {
        case 'happy':
          return 'तुम्ही आज आनंदी दिसत आहात. हे खूप छान आहे! हसत राहा.';
        case 'sad':
          return 'मला माफ करा की तुम्ही दुःखी आहात. तुमचे कुटुंब तुमच्यावर खूप प्रेम करते. मी कोणाला फोन करू का?';
        case 'anxious':
          return 'मला समजते की तुम्ही थोडे चिंतित आहात. कृपया दीर्घ श्वास घ्या. तुम्ही एकटे नाही आहात.';
        default:
          return 'माझ्याशी शेअर केल्याबद्दल धन्यवाद. तुमचा संदेश तुमच्या काळजीवाहकासाठी जतन केला आहे.';
      }
    } else if (lang == 'ta') {
      switch (mood) {
        case 'happy':
          return 'நீங்கள் இன்று மகிழ்ச்சியாக இருக்கிறீர்கள். இது அற்புதம்! சிரித்துக்கொண்டே இருங்கள்.';
        case 'sad':
          return 'நீங்கள் சோகமாக உணர்கிறீர்கள் என்று வருந்துகிறேன். உங்கள் குடும்பம் உங்களை மிகவும் நேசிக்கிறது. நான் யாரையாவது அழைக்கட்டுமா?';
        case 'anxious':
          return 'நீங்கள் கொஞ்சம் கவலையாக உணர்கிறீர்கள் என்று புரிகிறது. தயவுசெய்து ஆழமாக மூச்சு விடுங்கள். நீங்கள் தனியாக இல்லை.';
        default:
          return 'என்னுடன் பகிர்ந்ததற்கு நன்றி. உங்கள் செய்தி உங்கள் பராமரிப்பாளருக்காக சேமிக்கப்பட்டது.';
      }
    } else if (lang == 'te') {
      switch (mood) {
        case 'happy':
          return 'మీరు ఈరోజు సంతోషంగా ఉన్నారు. ఇది అద్భుతం! నవ్వుతూ ఉండండి.';
        case 'sad':
          return 'మీరు బాధగా ఉన్నారని విన్నందుకు క్షమించండి. మీ కుటుంబం మిమ్మల్ని చాలా ప్రేమిస్తుంది. నేను ఎవరికైనా ఫోన్ చేయాలా?';
        case 'anxious':
          return 'మీరు కొంచెం ఆందోళనగా ఉన్నారని అర్థమవుతోంది. దయచేసి లోతైన శ్వాస తీసుకోండి. మీరు ఒంటరిగా లేరు.';
        default:
          return 'నాతో పంచుకున్నందుకు ధన్యవాదాలు. మీ సందేశం మీ సంరక్షకుడి కోసం సేవ్ చేయబడింది.';
      }
    } else if (lang == 'gu') {
      switch (mood) {
        case 'happy':
          return 'તમે આજે ખુશ લાગો છો. આ અદ્ભુત છે! હસતા રહો.';
        case 'sad':
          return 'મને દુઃખ છે કે તમે ઉદાસ અનુભવો છો. તમારો પરિવાર તમને ખૂબ પ્રેમ કરે છે. શું હું કોઈને ફોન કરું?';
        case 'anxious':
          return 'હું સમજું છું કે તમે થોડા ચિંતિત અનુભવો છો. કૃપા કરીને ઊંડો શ્વાસ લો. તમે એકલા નથી.';
        default:
          return 'મારી સાથે શેર કરવા બદલ આભાર. તમારો સંદેશ તમારા સંભાળ રાખનાર માટે સાચવવામાં આવ્યો છે.';
      }
    } else if (lang == 'bn') {
      switch (mood) {
        case 'happy':
          return 'আপনি আজ খুশি দেখাচ্ছেন। এটা দুর্দান্ত! হাসতে থাকুন।';
        case 'sad':
          return 'আমি দুঃখিত যে আপনি দুঃখিত বোধ করছেন। আপনার পরিবার আপনাকে খুব ভালোবাসে। আমি কি কাউকে ফোন করব?';
        case 'anxious':
          return 'আমি বুঝতে পারছি আপনি একটু চিন্তিত বোধ করছেন। দয়া করে গভীর শ্বাস নিন। আপনি একা নন।';
        default:
          return 'আমার সাথে শেয়ার করার জন্য ধন্যবাদ। আপনার বার্তা আপনার যত্নশীলের জন্য সংরক্ষিত হয়েছে।';
      }
    } else {
      // English (default)
      switch (mood) {
        case 'happy':
          return 'You seem happy today. That is wonderful! Keep smiling.';
        case 'sad':
          return 'I am sorry you are feeling sad. Your family loves you very much. Would you like me to call someone?';
        case 'anxious':
          return 'I understand you are feeling a little worried. Please take a deep breath. You are not alone.';
        default:
          return 'Thank you for sharing with me. Your message has been saved for your caregiver.';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talk to Assistant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: 'Hear instructions',
            onPressed: _speakGreeting,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [

            // ── Permission error ──────────────────────────────────────────
            if (_permError != null)
              _permErrorCard(),

            // ── Status text ───────────────────────────────────────────────
            if (_permError == null)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  key: ValueKey('$_listening$_saving${_entry != null}$_initDone'),
                  !_initDone         ? '⏳  Requesting microphone...'
                    : _listening     ? '🎙️  Listening... speak now'
                    : _saving        ? '🤔  Thinking...'
                    : _entry != null ? '✅  Reply saved!'
                    : _sttReady      ? 'Press the mic to start speaking'
                    : 'Tap the mic to request microphone',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _listening
                      ? const Color(0xFF10B981)
                      : _saving
                        ? const Color(0xFFB57BFF)
                        : Colors.white70,
                    fontSize: 17, fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 32),

            // ── Mic button ────────────────────────────────────────────────
            GestureDetector(
              onTap: _toggleListening,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (_, child) => Transform.scale(
                  scale: _listening
                    ? 1.0 + (_pulseController.value * 0.12) : 1.0,
                  child: child,
                ),
                child: Container(
                  width: 130, height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _listening
                        ? [const Color(0xFF10B981), const Color(0xFF059669)]
                        : _saving
                          ? [const Color(0xFFB57BFF), const Color(0xFF7C3AED)]
                          : !_sttReady
                            ? [Colors.grey.shade700, Colors.grey.shade800]
                            : [const Color(0xFF7C3AED), const Color(0xFF5B21B6)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    boxShadow: [BoxShadow(
                      color: (_listening
                        ? const Color(0xFF10B981)
                        : _saving
                          ? const Color(0xFFB57BFF)
                          : const Color(0xFF7C3AED)).withOpacity(0.45),
                      blurRadius: _listening ? 40 : 20,
                      spreadRadius: _listening ? 10 : 2,
                    )],
                  ),
                  child: (_saving || !_initDone)
                    ? const Padding(
                        padding: EdgeInsets.all(36),
                        child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 3))
                    : Icon(
                        _listening ? Icons.stop_rounded
                          : !_sttReady ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                        color: Colors.white, size: 60,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── What you said ─────────────────────────────────────────────
            if (_spokenText.isNotEmpty)
              Column(children: [
                _bubble(
                  label: '🗣️  You said',
                  text: _spokenText,
                  bgColor: Colors.white.withOpacity(0.06),
                  borderColor: const Color(0xFF7C3AED).withOpacity(0.4),
                  textColor: Colors.white,
                ),
                const SizedBox(height: 12),
                // Manual save button
                if (_entry == null && !_saving)
                  ElevatedButton.icon(
                    onPressed: _saveJournal,
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Get Reply'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
                    ),
                  ),
              ]),

            const SizedBox(height: 12),

            // ── AI reply ──────────────────────────────────────────────────
            if (_entry != null)
              _aiReplyCard(),

            // ── Error ─────────────────────────────────────────────────────
            if (_error != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade400),
                ),
                child: Row(children: [
                  const Icon(Icons.error_outline, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_error!,
                    style: const TextStyle(color: Colors.red, fontSize: 13))),
                ]),
              ),

            const Spacer(),

            if (_entry != null)
              TextButton.icon(
                onPressed: () => setState(() {
                  _entry = null; _spokenText = ''; _error = null;
                }),
                icon: const Icon(Icons.refresh_rounded,
                  color: Color(0xFFB57BFF)),
                label: const Text('Talk again',
                  style: TextStyle(color: Color(0xFFB57BFF), fontSize: 15)),
              ),
          ]),
        ),
      ),
    );
  }

  // ── AI reply card ─────────────────────────────────────────────────────────
  Widget _aiReplyCard() {
    final mood    = _entry!.moodLabel ?? 'neutral';
    final summary = _entry!.aiSummary?.isNotEmpty == true
        ? _entry!.aiSummary!
        : _defaultReply(mood);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF065F46).withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.7)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header: mood emoji + label
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Text(_entry!.moodEmoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Assistant Reply',
                style: TextStyle(color: Colors.white38, fontSize: 11)),
              Text('Feeling: ${mood[0].toUpperCase()}${mood.substring(1)}',
                style: const TextStyle(
                  color: Color(0xFF10B981), fontSize: 14,
                  fontWeight: FontWeight.bold)),
            ]),
          ]),
          // Replay TTS button
          IconButton(
            onPressed: () => TtsService.speak(
              'I understand. $summary',
              locale: widget.elder.ttsLocale),
            icon: const Icon(Icons.volume_up_rounded,
              color: Color(0xFF10B981), size: 22),
            tooltip: 'Hear reply again',
          ),
        ]),
        const SizedBox(height: 10),
        const Divider(color: Colors.white12),
        const SizedBox(height: 8),
        // AI text reply
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.smart_toy_rounded,
              color: Color(0xFFB57BFF), size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(summary,
              style: const TextStyle(color: Colors.white,
                fontSize: 15, height: 1.6)),
          ),
        ]),
      ]),
    );
  }

  Widget _bubble({
    required String label, required String text,
    required Color bgColor, required Color borderColor,
    required Color textColor,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: borderColor),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
      const SizedBox(height: 6),
      Text(text, style: TextStyle(color: textColor, fontSize: 16, height: 1.5)),
    ]),
  );

  Widget _permErrorCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: Colors.orange.withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.orange.shade400),
    ),
    child: Column(children: [
      const Icon(Icons.mic_off_rounded, color: Colors.orange, size: 34),
      const SizedBox(height: 8),
      Text(_permError!, textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.orange, fontSize: 13, height: 1.5)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        ElevatedButton.icon(
          onPressed: () async {
            setState(() { _permError = null; _initDone = false; });
            await _initSpeech();
          },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Try Again'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange, foregroundColor: Colors.white),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () => openAppSettings(),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: const BorderSide(color: Colors.orange)),
          child: const Text('Settings'),
        ),
      ]),
    ]),
  );

  @override
  void dispose() {
    _stt.cancel();
    _pulseController.dispose();
    super.dispose();
  }
}