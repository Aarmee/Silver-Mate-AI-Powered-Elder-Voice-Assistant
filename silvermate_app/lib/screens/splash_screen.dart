import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/elder.dart';
import '../widgets/app_theme.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _ring1;
  late AnimationController _ring2;
  late AnimationController _ring3;
  late AnimationController _logo;
  late AnimationController _text;
  late AnimationController _bar;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _ring1 = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 2200))..repeat();
    _ring2 = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 3100))..repeat();
    _ring3 = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 1800))..repeat();
    _logo = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 900));
    _text = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 700));
    _bar  = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 2200));

    Future.delayed(const Duration(milliseconds: 300), () {
      _logo.forward();
      Future.delayed(const Duration(milliseconds: 400), () => _text.forward());
      Future.delayed(const Duration(milliseconds: 700), () => _bar.forward());
    });

    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await auth.init();
    if (!mounted) return;

    if (!auth.loggedIn) {
      _go(const LoginScreen()); return;
    }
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
      transitionDuration: const Duration(milliseconds: 500)));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity, height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0714), Color(0xFF130E28), Color(0xFF0D0B1A)],
            stops: [0, 0.5, 1],
            begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: Stack(alignment: Alignment.center, children: [

          // ── Pulsing glow rings ─────────────────────────────────────────────
          AnimatedBuilder(animation: _ring1, builder: (_, __) =>
            _glowRing(size.width * 0.85,
              AppColors.violet.withOpacity(0.06 * (1 - _ring1.value)),
              _ring1.value)),
          AnimatedBuilder(animation: _ring2, builder: (_, __) =>
            _glowRing(size.width * 0.65,
              AppColors.violetMd.withOpacity(0.09 * (1 - _ring2.value)),
              _ring2.value)),
          AnimatedBuilder(animation: _ring3, builder: (_, __) =>
            _glowRing(size.width * 0.48,
              AppColors.amber.withOpacity(0.07 * (1 - _ring3.value)),
              _ring3.value)),

          // ── Background glow blobs ─────────────────────────────────────────
          Positioned(top: size.height * 0.18, left: size.width * 0.1,
            child: _blob(180, AppColors.violet.withOpacity(0.18))),
          Positioned(bottom: size.height * 0.2, right: size.width * 0.05,
            child: _blob(140, AppColors.amber.withOpacity(0.10))),

          // ── Main content ──────────────────────────────────────────────────
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [

            // Logo ring + icon
            AnimatedBuilder(
              animation: CurvedAnimation(parent: _logo,
                curve: Curves.elasticOut),
              builder: (_, __) {
                final v = CurvedAnimation(parent: _logo,
                  curve: Curves.elasticOut).value;
                return Transform.scale(
                  scale: v,
                  child: Stack(alignment: Alignment.center, children: [
                    // Outer glow
                    Container(width: 140, height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(
                          color: AppColors.violet.withOpacity(0.55),
                          blurRadius: 60, spreadRadius: 10)])),
                    // Gradient ring
                    Container(width: 124, height: 124,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF9B4DCA), Color(0xFF5B1A9E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight))),
                    // Inner circle
                    Container(width: 94, height: 94,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface0,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.08), width: 1))),
                    // Icon
                    const Icon(Icons.favorite_rounded,
                      color: AppColors.violetLt, size: 46),
                  ]),
                );
              },
            ),
            const SizedBox(height: 36),

            // App name
            AnimatedBuilder(
              animation: CurvedAnimation(parent: _text,
                curve: Curves.easeOutCubic),
              builder: (_, __) {
                final v = CurvedAnimation(parent: _text,
                  curve: Curves.easeOutCubic).value;
                return Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - v)),
                    child: Column(children: [
                      const Text('Silver-Mate',
                        style: TextStyle(
                          color: AppColors.textHi,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          fontFamily: 'Nunito')),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: AppColors.amber.withOpacity(0.35))),
                        child: const Text('Your Caring Companion',
                          style: TextStyle(
                            color: AppColors.amberLt,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5))),
                    ]),
                  ),
                );
              },
            ),
            const SizedBox(height: 72),

            // Loading bar
            AnimatedBuilder(
              animation: CurvedAnimation(parent: _bar,
                curve: Curves.easeInOut),
              builder: (_, __) {
                final v = CurvedAnimation(parent: _bar,
                  curve: Curves.easeInOut).value;
                return Opacity(
                  opacity: v,
                  child: Column(children: [
                    SizedBox(
                      width: size.width * 0.55,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: null,
                          backgroundColor:
                            AppColors.surface2.withOpacity(0.5),
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.violetMd),
                          minHeight: 3))),
                    const SizedBox(height: 16),
                    const Text('Loading your profile…',
                      style: TextStyle(
                        color: AppColors.textMd,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                  ]),
                );
              },
            ),
          ]),

          // ── Version tag ───────────────────────────────────────────────────
          Positioned(bottom: 32,
            child: AnimatedBuilder(
              animation: _text,
              builder: (_, __) => Opacity(
                opacity: _text.value,
                child: const Text('v2.0  ·  Elder Care Platform',
                  style: TextStyle(
                    color: AppColors.textLo,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8))))),
        ]),
      ),
    );
  }

  Widget _glowRing(double size, Color color, double progress) {
    return Opacity(
      opacity: (1 - progress).clamp(0.0, 1.0),
      child: Container(
        width: size * (0.5 + progress * 0.5),
        height: size * (0.5 + progress * 0.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.5))));
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(
          color: color, blurRadius: size * 0.8)]));
  }

  @override
  void dispose() {
    _ring1.dispose(); _ring2.dispose(); _ring3.dispose();
    _logo.dispose(); _text.dispose(); _bar.dispose();
    super.dispose();
  }
}
