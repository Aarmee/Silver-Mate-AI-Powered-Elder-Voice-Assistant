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
      duration: const Duration(milliseconds: 700));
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
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [

        // ── Teal accent top bar ───────────────────────────────────────────
        Positioned(top: 0, left: 0, right: 0,
          child: Container(height: 4,
            decoration: const BoxDecoration(gradient: AppGradients.teal))),

        // ── Soft background blobs ─────────────────────────────────────────
        Positioned(top: -30, right: -30,
          child: Container(width: 180, height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.teal.withOpacity(0.07)))),
        Positioned(bottom: 60, left: -50,
          child: Container(width: 140, height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.tealLight.withOpacity(0.10)))),

        SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),

                  // ── Logo ─────────────────────────────────────────────────
                  Center(
                    child: Container(
                      width: 100, height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppGradients.teal,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.teal.withOpacity(0.3),
                            blurRadius: 30, spreadRadius: 4),
                        ],
                      ),
                      child: const Center(
                        child: Text('👴', style: TextStyle(fontSize: 46)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text('Silver-Mate',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textHi, fontSize: 32,
                      fontWeight: FontWeight.w900, letterSpacing: -0.3)),
                  const SizedBox(height: 6),
                  const Text('Sign in to continue',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMd, fontSize: 16)),
                  const SizedBox(height: 40),

                  // ── Info card ─────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.tealXLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderTeal)),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.info_outline_rounded,
                          color: AppColors.tealDark, size: 20)),
                      const SizedBox(width: 12),
                      const Expanded(child: Text(
                        'Use the username & password sent to your caregiver by email.',
                        style: TextStyle(
                          color: AppColors.tealDark,
                          fontSize: 13, height: 1.5))),
                    ]),
                  ),
                  const SizedBox(height: 28),

                  // ── Username ──────────────────────────────────────────────
                  SmField(
                    controller: _userCtrl,
                    label: 'Username',
                    icon: Icons.person_outline_rounded,
                    hint: 'e.g. ramesh1234',
                  ),
                  const SizedBox(height: 16),

                  // ── Password ──────────────────────────────────────────────
                  SmField(
                    controller: _passCtrl,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscure: !_showPw,
                    onSubmitted: (_) => _login(),
                    suffix: IconButton(
                      icon: Icon(
                        _showPw ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        color: AppColors.textLo, size: 22),
                      onPressed: () => setState(() => _showPw = !_showPw)),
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
                  const SizedBox(height: 36),

                  // ── Help text ─────────────────────────────────────────────
                  Center(child: Column(children: [
                    const Text('Forgot credentials?',
                      style: TextStyle(color: AppColors.textMd, fontSize: 14)),
                    const SizedBox(height: 4),
                    const Text(
                      'Ask your caregiver to check their email\nor generate new credentials from the dashboard.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textLo, fontSize: 13, height: 1.5)),
                  ])),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  void dispose() {
    _userCtrl.dispose(); _passCtrl.dispose(); _fadeCtrl.dispose();
    super.dispose();
  }
}
