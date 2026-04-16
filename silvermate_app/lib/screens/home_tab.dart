import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/elder.dart';
import '../providers/auth_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/api_service.dart';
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

    return Container(
      color: AppColors.bg,
      child: SafeArea(
        child: CustomScrollView(
          slivers: [

            // ── Header ──────────────────────────────────────────────────────
            SliverToBoxAdapter(child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_greeting,
                      style: const TextStyle(
                        color: Colors.white70, fontSize: 14,
                        fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(elder.name,
                      style: const TextStyle(
                        color: Colors.white, fontSize: 28,
                        fontWeight: FontWeight.w900)),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text(elder.languageName,
                        style: const TextStyle(
                          color: Colors.white, fontSize: 12,
                          fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  GestureDetector(
                    onTap: () => _logout(context),
                    child: Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3))),
                      child: const Icon(Icons.logout_rounded,
                        color: Colors.white, size: 22))),
                ],
              ),
            )),

            // ── Active reminder alert ────────────────────────────────────────
            if (reminders.isNotEmpty)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: GestureDetector(
                  onTap: () => onTabChange(0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.tealXLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.borderTeal),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.teal.withOpacity(0.12),
                          blurRadius: 16, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.notifications_active_rounded,
                          color: AppColors.tealDark, size: 24)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${reminders.length} medicine reminder${reminders.length > 1 ? "s" : ""} today',
                            style: const TextStyle(
                              color: AppColors.textHi,
                              fontSize: 16, fontWeight: FontWeight.w800)),
                          const Text('Tap to view schedule',
                            style: TextStyle(
                              color: AppColors.textMd, fontSize: 13)),
                        ])),
                      const Icon(Icons.arrow_forward_ios_rounded,
                        color: AppColors.teal, size: 16),
                    ]),
                  ),
                ),
              )),

            // ── Section label ────────────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: const SmSectionLabel('What do you need?'),
            )),

            // ── 2×2 action grid ──────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.05,
                ),
                delegate: SliverChildListDelegate([
                  _GridCard(
                    label: 'Talk to AI',
                    sublabel: 'Share your feelings',
                    icon: Icons.mic_rounded,
                    color: AppColors.teal,
                    bgColor: AppColors.tealXLight,
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) =>
                        JournalScreen(elder: elder))),
                  ),
                  _GridCard(
                    label: 'Medicines',
                    sublabel: '${reminders.length} today',
                    icon: Icons.medication_rounded,
                    color: const Color(0xFF8B5CF6),
                    bgColor: const Color(0xFFF5F3FF),
                    onTap: () => onTabChange(0),
                  ),
                  _GridCard(
                    label: 'Music',
                    sublabel: 'Bhajan & songs',
                    icon: Icons.music_note_rounded,
                    color: AppColors.green,
                    bgColor: AppColors.greenLight,
                    onTap: () => _openMusic(context),
                  ),
                  _GridCard(
                    label: 'Call Family',
                    sublabel: 'Dial a contact',
                    icon: Icons.phone_rounded,
                    color: AppColors.amber,
                    bgColor: AppColors.amberLight,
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
                    color: AppColors.surface0,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderTeal),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.teal.withOpacity(0.06),
                        blurRadius: 12, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volume_up_rounded,
                        color: AppColors.teal, size: 22),
                      SizedBox(width: 10),
                      Text('Hear greeting again',
                        style: TextStyle(
                          color: AppColors.tealDark,
                          fontSize: 16, fontWeight: FontWeight.w600)),
                    ]),
                ),
              ),
            )),

            // ── SOS Emergency Button ──────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: _SosButton(elder: elder),
            )),

            const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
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
      'hi': 'आप कैसे हैं आज?', 'mr': 'तुम्ही आज कसे आहात?',
      'gu': 'તમે આજે કેવા છો?', 'ta': 'நீங்கள் இன்று எப்படி இருக்கிறீர்கள்?',
      'te': 'మీరు ఈరోజు ఎలా ఉన్నారు?', 'bn': 'আপনি আজ কেমন আছেন?',
      'en': 'How are you today?',
    };
    final lang = elder.language;
    final g    = (timeWords[lang] ?? timeWords['en']!)[part]!;
    final how  = howAreYou[lang] ?? howAreYou['en']!;
    await TtsService.speak('$g, ${elder.name}! $how', locale: elder.ttsLocale);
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
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Call Family',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 20, fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Enter phone number:',
          style: TextStyle(color: AppColors.textMd, fontSize: 15)),
        const SizedBox(height: 14),
        TextField(
          controller: ctrl, keyboardType: TextInputType.phone,
          style: const TextStyle(color: AppColors.textHi,
            fontSize: 18, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            hintText: '9876543210',
            hintStyle: const TextStyle(color: AppColors.textLo),
            prefixIcon: const Icon(Icons.phone_rounded, color: AppColors.teal),
            filled: true, fillColor: AppColors.surface1,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderTeal)))),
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              gradient: AppGradients.teal,
              borderRadius: BorderRadius.circular(12)),
            child: const Text('Call',
              style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w800, fontSize: 15)))),
      ],
    ));
  }

  void _logout(BuildContext context) {
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

// ── Grid action card ──────────────────────────────────────────────────────────
class _GridCard extends StatefulWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _GridCard({
    required this.label, required this.sublabel,
    required this.icon, required this.color,
    required this.bgColor, required this.onTap});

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
          color: widget.bgColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: widget.color.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(0.12),
              blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14)),
              child: Icon(widget.icon, color: widget.color, size: 26)),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.label,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.color,
                  fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(widget.sublabel,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.color.withOpacity(0.65),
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


// ── SOS Emergency Button ──────────────────────────────────────────────────────
class _SosButton extends StatefulWidget {
  final Elder elder;
  const _SosButton({required this.elder});

  @override
  State<_SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<_SosButton> {
  bool _sending = false;

  Future<void> _triggerSos() async {
    setState(() => _sending = true);
    try {
      // Try to get location — send SOS regardless of whether it succeeds
      double? lat, lng;
      try {
        final permission = await Geolocator.checkPermission();
        LocationPermission perm = permission;
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
        }
      } catch (_) {
        // Location failed — still send SOS without it
      }

      await ApiService.sendSos(widget.elder.id, lat: lat, lng: lng);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🚨 SOS alert sent to your caregiver!'),
            backgroundColor: Color(0xFFDC2626),
            duration: Duration(seconds: 4),
          ),
        );
        await TtsService.speak(
          'SOS alert sent. Your caregiver has been notified.',
          locale: widget.elder.ttsLocale,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send SOS: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _sending ? null : _triggerSos,
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFDC2626).withOpacity(0.4),
              blurRadius: 16, offset: const Offset(0, 6)),
          ],
        ),
        child: _sending
            ? const Center(
                child: SizedBox(
                  width: 28, height: 28,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 3)))
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sos_rounded, color: Colors.white, size: 30),
                  SizedBox(width: 12),
                  Text('SOS — Emergency Alert',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3)),
                ],
              ),
      ),
    );
  }
}
