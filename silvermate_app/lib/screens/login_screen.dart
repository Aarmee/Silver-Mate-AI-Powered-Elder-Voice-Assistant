import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/elder.dart';
import '../widgets/app_theme.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool    _loading = false;
  bool    _showPw  = false;
  String? _error;

  late AnimationController _fadeCtrl;
  late Animation<double>   _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    Future.delayed(const Duration(milliseconds: 100), _fadeCtrl.forward);
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text;
    if (user.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please enter your username and password');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await context.read<AuthProvider>().elderLogin(user, pass);
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final elder = Elder(
        id: auth.elderId!, name: auth.elderName ?? 'Elder',
        language: auth.elderLang ?? 'hi', isActive: true,
        caregiverId: auth.caregiverId);
      Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => MainShell(elder: elder)));
    } catch (e) {
      setState(() =>
        _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0714), Color(0xFF130E28)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: Stack(children: [
          // Glow blobs
          Positioned(top: -60, right: -60,
            child: _blob(220, AppColors.violet.withOpacity(0.18))),
          Positioned(bottom: size.height * 0.15, left: -80,
            child: _blob(180, AppColors.amber.withOpacity(0.10))),

          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 36),

                    // ── Logo ────────────────────────────────────────────────
                    Center(child: Stack(alignment: Alignment.center,
                      children: [
                        Container(width: 110, height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(
                              color: AppColors.violet.withOpacity(0.5),
                              blurRadius: 50, spreadRadius: 5)])),
                        Container(width: 96, height: 96,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFF9B4DCA), Color(0xFF5B1A9E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight))),
                        Container(width: 72, height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface0,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.06))),
                          child: const Icon(Icons.favorite_rounded,
                            color: AppColors.violetLt, size: 36)),
                      ],
                    )),
                    const SizedBox(height: 24),

                    const Text('Silver-Mate',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textHi,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3)),
                    const SizedBox(height: 6),
                    const Text('Sign in to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMd, fontSize: 16)),
                    const SizedBox(height: 44),

                    // ── Credential hint box ──────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface1,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.amber.withOpacity(0.3))),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.info_outline_rounded,
                            color: AppColors.amberLt, size: 20)),
                        const SizedBox(width: 12),
                        const Expanded(child: Text(
                          'Use the username & password sent to your caregiver by email.',
                          style: TextStyle(
                            color: AppColors.textMd,
                            fontSize: 13, height: 1.5))),
                      ]),
                    ),
                    const SizedBox(height: 28),

                    // ── Username ─────────────────────────────────────────────
                    SmField(
                      controller: _userCtrl,
                      label: 'Username',
                      icon: Icons.person_outline_rounded,
                      hint: 'e.g. ramesh1234',
                    ),
                    const SizedBox(height: 16),

                    // ── Password ─────────────────────────────────────────────
                    SmField(
                      controller: _passCtrl,
                      label: 'Password',
                      icon: Icons.lock_outline_rounded,
                      obscure: !_showPw,
                      onSubmitted: (_) => _login(),
                      suffix: IconButton(
                        icon: Icon(
                          _showPw
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                          color: AppColors.textLo, size: 22),
                        onPressed: () =>
                          setState(() => _showPw = !_showPw)),
                    ),
                    const SizedBox(height: 24),

                    if (_error != null) ...[
                      SmErrorBanner(_error!),
                      const SizedBox(height: 20),
                    ],

                    // ── Sign in button ────────────────────────────────────────
                    SmPrimaryButton(
                      label: 'Sign In',
                      icon: Icons.login_rounded,
                      loading: _loading,
                      onTap: _login,
                    ),
                    const SizedBox(height: 40),

                    // Help text
                    Center(child: Column(children: [
                      const Text('Forgot credentials?',
                        style: TextStyle(
                          color: AppColors.textMd, fontSize: 14)),
                      const SizedBox(height: 4),
                      const Text(
                        'Ask your caregiver to check their email\nor generate new credentials from the dashboard.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textLo,
                          fontSize: 13, height: 1.5)),
                    ])),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _blob(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      boxShadow: [BoxShadow(color: color, blurRadius: size * 0.8)]));

  @override
  void dispose() {
    _userCtrl.dispose(); _passCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }
}
