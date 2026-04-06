import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/elder.dart';
import '../providers/auth_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/tts_service.dart';
import '../widgets/app_theme.dart';
import 'journal_screen.dart';
import 'login_screen.dart';

class HomeTab extends StatelessWidget {
  final Elder elder;
  final void Function(int) onTabChange;

  const HomeTab({super.key, required this.elder, required this.onTabChange});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return '🌅  Good Morning';
    if (h < 17) return '☀️  Good Afternoon';
    return '🌙  Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderProvider>().reminders;
    final size = MediaQuery.of(context).size;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A0714), Color(0xFF130E28), Color(0xFF0D0B1A)],
          stops: [0, 0.5, 1],
          begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [

            // ── Header ──────────────────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting,
                        style: const TextStyle(
                          color: AppColors.amberLt,
                          fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(elder.name,
                        style: const TextStyle(
                          color: AppColors.textHi,
                          fontSize: 26, fontWeight: FontWeight.w900)),
                      Text(elder.languageName,
                        style: const TextStyle(
                          color: AppColors.textMd,
                          fontSize: 13, fontWeight: FontWeight.w600)),
                    ]),
                  GestureDetector(
                    onTap: () => _logout(context),
                    child: Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surface1,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border)),
                      child: const Icon(Icons.logout_rounded,
                        color: AppColors.textMd, size: 22))),
                ],
              ),
            )),

            // ── Active reminder alert ────────────────────────────────────────
            if (reminders.isNotEmpty)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: GestureDetector(
                  onTap: () => onTabChange(0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: AppGradients.violet,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(
                        color: AppColors.violet.withOpacity(0.4),
                        blurRadius: 20, offset: const Offset(0, 8))]),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12)),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Colors.white, size: 24)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${reminders.length} medicine reminder${reminders.length > 1 ? "s" : ""} today',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16, fontWeight: FontWeight.w800)),
                          const Text('Tap to view schedule',
                            style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                        ])),
                      const Icon(Icons.arrow_forward_ios_rounded,
                        color: Colors.white60, size: 16),
                    ]),
                  ),
                ),
              )),

            // ── Section: What do you need ────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: const SmSectionLabel('What do you need?'),
            )),

            // ── Main 2×2 action grid ─────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
                delegate: SliverChildListDelegate([
                  // Talk to AI — large feature card
                  _GridCard(
                    label: 'Talk to AI',
                    sublabel: 'Share your feelings',
                    icon: Icons.mic_rounded,
                    gradient: AppGradients.violet,
                    shadowColor: AppColors.violet,
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) =>
                        JournalScreen(elder: elder))),
                  ),
                  // Medicines
                  _GridCard(
                    label: 'Medicines',
                    sublabel: '${reminders.length} today',
                    icon: Icons.medication_rounded,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E1065), Color(0xFF1A0840)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                    shadowColor: AppColors.surface3,
                    iconBgColor: AppColors.violet.withOpacity(0.3),
                    onTap: () => onTabChange(0),
                  ),
                  // Music
                  _GridCard(
                    label: 'Music',
                    sublabel: 'Bhajan & songs',
                    icon: Icons.music_note_rounded,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF064E3B), Color(0xFF022C22)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                    shadowColor: AppColors.green,
                    iconBgColor: AppColors.green.withOpacity(0.25),
                    onTap: () => _openMusic(context),
                  ),
                  // Call family
                  _GridCard(
                    label: 'Call Family',
                    sublabel: 'Dial a contact',
                    icon: Icons.phone_rounded,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF78350F), Color(0xFF451A03)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                    shadowColor: AppColors.amber,
                    iconBgColor: AppColors.amber.withOpacity(0.25),
                    onTap: () => _openCall(context),
                  ),
                ]),
              ),
            ),

            // ── Hear greeting ─────────────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: GestureDetector(
                onTap: () => _greet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16, horizontal: 22),
                  decoration: BoxDecoration(
                    color: AppColors.surface1,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volume_up_rounded,
                        color: AppColors.violetLt, size: 22),
                      SizedBox(width: 10),
                      Text('Hear greeting again',
                        style: TextStyle(
                          color: AppColors.textMd,
                          fontSize: 16, fontWeight: FontWeight.w600)),
                    ])),
              ),
            )),
            const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
          ],
        ),
      ),
    );
  }

  Future<void> _greet(BuildContext context) async {
    final h    = DateTime.now().hour;
    final part = h < 12 ? 'm' : h < 17 ? 'a' : 'e';
    const timeWords = {
      'hi': {'m':'सुप्रभात',     'a':'नमस्ते',       'e':'शुभ संध्या'},
      'mr': {'m':'सुप्रभात',     'a':'नमस्कार',      'e':'शुभ संध्याकाळ'},
      'gu': {'m':'સુપ્રભાત',     'a':'નમસ્તે',        'e':'શુભ સાંજ'},
      'ta': {'m':'காலை வணக்கம்','a':'மதிய வணக்கம்', 'e':'மாலை வணக்கம்'},
      'te': {'m':'శుభోదయం',      'a':'నమస్కారం',      'e':'శుభ సాయంత్రం'},
      'bn': {'m':'সুপ্রভাত',     'a':'নমস্কার',       'e':'শুভ সন্ধ্যা'},
      'en': {'m':'Good morning', 'a':'Good afternoon','e':'Good evening'},
    };
    const howAreYou = {
      'hi': 'आप कैसे हैं आज?',
      'mr': 'तुम्ही आज कसे आहात?',
      'gu': 'તમે આજે કેવા છો?',
      'ta': 'நீங்கள் இன்று எப்படி இருக்கிறீர்கள்?',
      'te': 'మీరు ఈరోజు ఎలా ఉన్నారు?',
      'bn': 'আপনি আজ কেমন আছেন?',
      'en': 'How are you today?',
    };
    final lang = elder.language;
    final g    = (timeWords[lang] ?? timeWords['en']!)[part]!;
    final how  = howAreYou[lang] ?? howAreYou['en']!;
    await TtsService.speak('$g, ${elder.name}! $how',
        locale: elder.ttsLocale);
  }

  void _openMusic(BuildContext context) {
    final q = Uri.encodeComponent(
      elder.language == 'hi' ? 'hindi bhajan devotional songs' :
      elder.language == 'ta' ? 'tamil devotional songs' :
      elder.language == 'te' ? 'telugu devotional songs' :
      elder.language == 'gu' ? 'gujarati bhajan' :
      elder.language == 'mr' ? 'marathi bhakti geet' :
      'devotional songs for elderly');
    launchUrl(Uri.parse('https://www.youtube.com/results?search_query=$q'),
      mode: LaunchMode.externalApplication);
  }

  void _openCall(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20)),
      title: const Text('Call Family',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 20, fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Enter phone number:',
          style: TextStyle(color: AppColors.textMd, fontSize: 15)),
        const SizedBox(height: 14),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.phone,
          style: const TextStyle(
            color: AppColors.textHi, fontSize: 18,
            fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            hintText: '9876543210',
            hintStyle: const TextStyle(color: AppColors.textLo),
            prefixIcon: const Icon(Icons.phone_rounded,
              color: AppColors.amber),
            filled: true,
            fillColor: AppColors.surface2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none))),
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel',
            style: TextStyle(color: AppColors.textMd))),
        GestureDetector(
          onTap: () {
            Navigator.pop(context);
            final n = ctrl.text.trim();
            if (n.isNotEmpty) launchUrl(Uri.parse('tel:$n'));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              gradient: AppGradients.amber,
              borderRadius: BorderRadius.circular(12)),
            child: const Text('Call',
              style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w800, fontSize: 15)))),
      ],
    ));
  }

  void _logout(BuildContext context) {
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20)),
      title: const Text('Sign Out',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 20, fontWeight: FontWeight.w800)),
      content: const Text('Are you sure you want to sign out?',
        style: TextStyle(color: AppColors.textMd, fontSize: 15)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel',
            style: TextStyle(color: AppColors.textMd))),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            await context.read<AuthProvider>().logout();
            context.read<ReminderProvider>().clear();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false);
            }
          },
          child: const Text('Sign Out',
            style: TextStyle(color: AppColors.rose,
              fontWeight: FontWeight.w800))),
      ],
    ));
  }
}

// ── Reusable grid action card ─────────────────────────────────────────────────
class _GridCard extends StatefulWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final Gradient gradient;
  final Color shadowColor;
  final Color? iconBgColor;
  final VoidCallback onTap;

  const _GridCard({
    required this.label, required this.sublabel,
    required this.icon, required this.gradient,
    required this.shadowColor, this.iconBgColor,
    required this.onTap});

  @override
  State<_GridCard> createState() => _GridCardState();
}

class _GridCardState extends State<_GridCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _scale;

  @override
  void initState() {
    super.initState();
    _scale = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.95, upperBound: 1.0, value: 1.0);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _scale.reverse(),
    onTapUp:   (_) { _scale.forward(); widget.onTap(); },
    onTapCancel: () => _scale.forward(),
    child: ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
          boxShadow: [BoxShadow(
            color: widget.shadowColor.withOpacity(0.35),
            blurRadius: 20, offset: const Offset(0, 8))]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: widget.iconBgColor ??
                  Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14)),
              child: Icon(widget.icon,
                color: Colors.white, size: 26)),
            Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(widget.sublabel,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() { _scale.dispose(); super.dispose(); }
}
