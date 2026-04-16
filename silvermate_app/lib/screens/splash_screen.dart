import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../models/elder.dart';
import '../widgets/app_theme.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import 'reminder_call_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late AnimationController _barCtrl;
  late AnimationController _taglineCtrl;

  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _textFade;
  late Animation<Offset> _textSlide;
  late Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    _logoCtrl    = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _textCtrl    = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _barCtrl     = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
    _taglineCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

    _logoScale   = CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut);
    _logoFade    = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeIn);
    _textFade    = CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut);
    _textSlide   = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _taglineFade = CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOut);

    Future.delayed(const Duration(milliseconds: 200), () {
      _logoCtrl.forward();
      Future.delayed(const Duration(milliseconds: 500), () => _textCtrl.forward());
      Future.delayed(const Duration(milliseconds: 800), () => _taglineCtrl.forward());
      Future.delayed(const Duration(milliseconds: 600), () => _barCtrl.forward());
    });

    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final alarmPayload = prefs.getString('flutter.pending_alarm_payload');
    if (alarmPayload != null && alarmPayload.isNotEmpty && mounted) {
      await prefs.remove('flutter.pending_alarm_payload');
      try {
        final data       = jsonDecode(alarmPayload) as Map<String, dynamic>;
        final reminderId = data['reminder_id']   as int?    ?? 0;
        final elderId    = data['elder_id']       as int?    ?? 0;
        final elderName  = data['elder_name']     as String? ?? '';
        final lang       = data['elder_language'] as String? ?? 'hi';
        final medicine   = data['medicine_name']  as String? ?? 'Medicine';
        final time       = data['reminder_time']  as String? ?? '';
        _go(ReminderCallScreen(
          medicineName: medicine, elderName: elderName,
          elderId: elderId, reminderId: reminderId, time: time, lang: lang,
        ));
        return;
      } catch (_) {}
    }

    await Future.delayed(const Duration(milliseconds: 2600));
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await auth.init();
    if (!mounted) return;

    if (!auth.loggedIn) { _go(const LoginScreen()); return; }
    final elder = Elder(
      id: auth.elderId!, name: auth.elderName ?? 'Elder',
      language: auth.elderLang ?? 'hi', isActive: true,
      caregiverId: auth.caregiverId);
    _go(MainShell(elder: elder));
  }

  void _go(Widget w) => Navigator.pushReplacement(context,
    PageRouteBuilder(
      pageBuilder: (_, __, ___) => w,
      transitionsBuilder: (_, a, __, child) =>
        FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 400)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [

        // ── Soft teal blob top-right ──────────────────────────────────────
        Positioned(top: -40, right: -40,
          child: Container(
            width: 200, height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.teal.withOpacity(0.08),
            ),
          )),

        // ── Soft teal blob bottom-left ────────────────────────────────────
        Positioned(bottom: 80, left: -60,
          child: Container(
            width: 160, height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.tealLight.withOpacity(0.12),
            ),
          )),

        // ── Teal accent line at top ───────────────────────────────────────
        Positioned(top: 0, left: 0, right: 0,
          child: Container(
            height: 4,
            decoration: const BoxDecoration(gradient: AppGradients.teal),
          )),

        // ── Main content — full screen, centered ──────────────────────────
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // Logo circle
              ScaleTransition(
                scale: _logoScale,
                child: FadeTransition(
                  opacity: _logoFade,
                  child: Container(
                    width: 120, height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.teal,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.teal.withOpacity(0.3),
                          blurRadius: 40, spreadRadius: 8),
                      ],
                    ),
                    child: const Center(
                      child: Text('👴', style: TextStyle(fontSize: 52)),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // App name
              SlideTransition(
                position: _textSlide,
                child: FadeTransition(
                  opacity: _textFade,
                  child: const Text(
                    'Silver-Mate',
                    style: TextStyle(
                      color: AppColors.textHi,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      fontFamily: 'Nunito',
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Tagline
              FadeTransition(
                opacity: _taglineFade,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Caring Companion for Your Loved Ones',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.tealDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 60),

              // Loading indicator
              AnimatedBuilder(
                animation: _barCtrl,
                builder: (_, __) => Opacity(
                  opacity: _barCtrl.value,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      width: 180,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: null,
                          backgroundColor: AppColors.tealXLight,
                          valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                          minHeight: 3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Loading your profile…',
                      style: TextStyle(
                        color: AppColors.textLo,
                        fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  @override
  void dispose() {
    _logoCtrl.dispose(); _textCtrl.dispose();
    _barCtrl.dispose(); _taglineCtrl.dispose();
    super.dispose();
  }
}
