import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/elder.dart';
import '../providers/reminder_provider.dart';
import '../services/tts_service.dart';
import '../services/background_service_simple.dart';
import 'reminder_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final Elder elder;
  const HomeScreen({super.key, required this.elder});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<ReminderProvider>()
          .syncReminders(elderId: widget.elder.id);
      _greet();

      // ── Save elder context so reminder service can fire reminders ──────
      await SimpleReminderService.saveContext(
        elderId:   widget.elder.id,
        elderLang: widget.elder.language,
        baseUrl:   AppConfig.baseUrl,
      );
    });
  }

  Future<void> _greet() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final h = DateTime.now().hour;
    final greeting = _getGreeting(h);
    await TtsService.speak(greeting, locale: widget.elder.ttsLocale);
  }

  String _getGreeting(int hour) {
    final name = widget.elder.name;
    final lang = widget.elder.language;
    
    if (lang == 'hi') {
      if (hour < 12) return 'सुप्रभात $name। आज आप कैसे हैं?';
      if (hour < 17) return 'नमस्ते $name। आज आप कैसे हैं?';
      return 'शुभ संध्या $name। आज आप कैसे हैं?';
    } else if (lang == 'mr') {
      if (hour < 12) return 'सुप्रभात $name। आज तुम्ही कसे आहात?';
      if (hour < 17) return 'नमस्कार $name। आज तुम्ही कसे आहात?';
      return 'शुभ संध्याकाळ $name। आज तुम्ही कसे आहात?';
    } else if (lang == 'ta') {
      if (hour < 12) return 'காலை வணக்கம் $name। இன்று நீங்கள் எப்படி இருக்கிறீர்கள்?';
      if (hour < 17) return 'மதிய வணக்கம் $name। இன்று நீங்கள் எப்படி இருக்கிறீர்கள்?';
      return 'மாலை வணக்கம் $name। இன்று நீங்கள் எப்படி இருக்கிறீர்கள்?';
    } else if (lang == 'te') {
      if (hour < 12) return 'శుభోదయం $name। ఈరోజు మీరు ఎలా ఉన్నారు?';
      if (hour < 17) return 'నమస్కారం $name। ఈరోజు మీరు ఎలా ఉన్నారు?';
      return 'శుభ సాయంత్రం $name। ఈరోజు మీరు ఎలా ఉన్నారు?';
    } else if (lang == 'gu') {
      if (hour < 12) return 'સુપ્રભાત $name। આજે તમે કેવા છો?';
      if (hour < 17) return 'નમસ્તે $name। આજે તમે કેવા છો?';
      return 'શુભ સાંજ $name। આજે તમે કેવા છો?';
    } else if (lang == 'bn') {
      if (hour < 12) return 'সুপ্রভাত $name। আজ আপনি কেমন আছেন?';
      if (hour < 17) return 'নমস্কার $name। আজ আপনি কেমন আছেন?';
      return 'শুভ সন্ধ্যা $name। আজ আপনি কেমন আছেন?';
    } else {
      // English (default)
      if (hour < 12) return 'Good morning $name. How are you today?';
      if (hour < 17) return 'Good afternoon $name. How are you today?';
      return 'Good evening $name. How are you today?';
    }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return '🌅 Good Morning';
    if (h < 17) return '☀️ Good Afternoon';
    return '🌙 Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderProvider>().reminders;

    return Scaffold(
      body: SafeArea(child: Column(children: [
        _topBar(context),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            if (reminders.isNotEmpty) ...[
              _reminderBanner(reminders.length),
              const SizedBox(height: 20),
            ],

            const Text('WHAT DO YOU NEED?',
              style: TextStyle(color: Color(0xFFB57BFF), fontSize: 12,
                fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 14),

            _bigBtn("Today's Medicines",
              '${reminders.length} reminder${reminders.length != 1 ? "s" : ""} today',
              Icons.medication_rounded,
              [const Color(0xFF7C3AED), const Color(0xFF5B21B6)],
              () => _push(context, ReminderScreen(elder: widget.elder))),
            const SizedBox(height: 14),

            _bigBtn('Talk to Assistant', 'Share how you feel today',
              Icons.mic_rounded,
              [const Color(0xFF0369A1), const Color(0xFF0EA5E9)],
              () => _push(context, JournalScreen(elder: widget.elder))),
            const SizedBox(height: 24),

            const Text('QUICK ACTIONS',
              style: TextStyle(color: Color(0xFFB57BFF), fontSize: 12,
                fontWeight: FontWeight.w700, letterSpacing: 1.2)),
            const SizedBox(height: 14),

            Row(children: [
              Expanded(child: _smallBtn('Music',
                Icons.music_note_rounded, const Color(0xFF059669),
                () => _soon(context, 'Music'))),
              const SizedBox(width: 12),
              Expanded(child: _smallBtn('Call Family',
                Icons.phone_rounded, const Color(0xFFD97706),
                () => _soon(context, 'Calls'))),
              const SizedBox(width: 12),
              Expanded(child: _smallBtn('My Profile',
                Icons.person_rounded, const Color(0xFF0891B2),
                () => _push(context, ProfileScreen(elder: widget.elder)))),
            ]),

            const SizedBox(height: 22),
            GestureDetector(
              onTap: _greet,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.1))),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.volume_up_rounded,
                      color: Color(0xFFB57BFF), size: 20),
                    SizedBox(width: 10),
                    Text('Hear greeting again',
                      style: TextStyle(color: Colors.white60, fontSize: 15)),
                  ]),
              ),
            ),
          ]),
        )),
      ])),
    );
  }

  Widget _topBar(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
    decoration: BoxDecoration(color: const Color(0xFF2D1458),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3),
        blurRadius: 8, offset: const Offset(0, 2))]),
    child: Row(children: [
      CircleAvatar(radius: 24, backgroundColor: const Color(0xFF7C3AED),
        child: Text(
          widget.elder.name.isNotEmpty ? widget.elder.name[0].toUpperCase() : '?',
          style: const TextStyle(color: Colors.white, fontSize: 20,
            fontWeight: FontWeight.bold))),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_greeting,
            style: const TextStyle(color: Color(0xFFB57BFF), fontSize: 13)),
          Text(widget.elder.name,
            style: const TextStyle(color: Colors.white, fontSize: 20,
              fontWeight: FontWeight.bold)),
        ])),
      IconButton(
        tooltip: 'Switch Profile',
        icon: const Icon(Icons.switch_account_rounded,
          color: Colors.white54, size: 26),
        onPressed: () => Navigator.pop(context)),
    ]),
  );

  Widget _reminderBanner(int count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [
        const Color(0xFF7C3AED).withOpacity(0.25),
        const Color(0xFF7C3AED).withOpacity(0.08),
      ]),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.5))),
    child: Row(children: [
      const Icon(Icons.notifications_active_rounded,
        color: Color(0xFFB57BFF), size: 22),
      const SizedBox(width: 12),
      Expanded(child: Text('$count reminder${count > 1 ? "s" : ""} today',
        style: const TextStyle(color: Colors.white, fontSize: 15))),
      const Icon(Icons.arrow_forward_ios_rounded,
        color: Colors.white38, size: 14),
    ]),
  );

  Widget _bigBtn(String label, String sub, IconData icon,
      List<Color> colors, VoidCallback onTap) =>
    GestureDetector(onTap: onTap, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors,
          begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: colors[0].withOpacity(0.4),
          blurRadius: 16, offset: const Offset(0, 6))]),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Colors.white, size: 30)),
        const SizedBox(width: 18),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 20,
              fontWeight: FontWeight.bold)),
            Text(sub, style: TextStyle(
              color: Colors.white.withOpacity(0.7), fontSize: 13)),
          ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white60, size: 16),
      ]),
    ));

  Widget _smallBtn(String label, IconData icon, Color color, VoidCallback onTap) =>
    GestureDetector(onTap: onTap, child: Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4))),
      child: Column(children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(color: color, fontSize: 13,
          fontWeight: FontWeight.w600)),
      ]),
    ));

  void _push(BuildContext ctx, Widget screen) =>
    Navigator.push(ctx, MaterialPageRoute(builder: (_) => screen));

  void _soon(BuildContext ctx, String name) =>
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text('$name coming in Phase 3 🚀'),
      backgroundColor: const Color(0xFF7C3AED),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
}