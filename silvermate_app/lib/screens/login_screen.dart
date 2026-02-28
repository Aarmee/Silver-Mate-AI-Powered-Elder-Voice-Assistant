// ── Login Screen ─────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import '../widgets/sm_widgets.dart';
import 'register_screen.dart';
import 'elder_select_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool    _loading = false;
  bool    _showPw  = false;
  String? _error;

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please fill in all fields'); return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address'); return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await context.read<AuthProvider>().login(email, pass);
      if (!mounted) return;
      await context.read<ElderProvider>().loadElders(
          context.read<AuthProvider>().token!);
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const ElderSelectScreen()));
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 50),
              // Logo
              Center(child: Container(
                width: 90, height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFFB57BFF)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                  boxShadow: [BoxShadow(
                    color: const Color(0xFF7C3AED).withOpacity(0.45),
                    blurRadius: 28, spreadRadius: 4)],
                ),
                child: const Icon(Icons.favorite_rounded,
                  color: Colors.white, size: 46),
              )),
              const SizedBox(height: 22),
              const Text('Welcome back',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 28,
                  fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Sign in to Silver-Mate',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 15)),
              const SizedBox(height: 42),

              SmTextField(controller: _emailCtrl, label: 'Email address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 14),

              // Password with show/hide
              TextField(
                controller: _passCtrl, obscureText: !_showPw,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline,
                    color: Color(0xFFB57BFF)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPw ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white38, size: 20),
                    onPressed: () => setState(() => _showPw = !_showPw)),
                ),
              ),
              const SizedBox(height: 18),

              if (_error != null) ...[
                SmErrorBanner(_error!), const SizedBox(height: 14),
              ],

              SmButton(label: 'Sign In', icon: Icons.login_rounded,
                loading: _loading, onTap: _login),
              const SizedBox(height: 28),

              Row(children: const [
                Expanded(child: Divider(color: Colors.white12)),
                Padding(padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Text("New here?",
                    style: TextStyle(color: Colors.white38, fontSize: 13))),
                Expanded(child: Divider(color: Colors.white12)),
              ]),
              const SizedBox(height: 18),

              OutlinedButton(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen())),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB57BFF),
                  side: const BorderSide(color: Color(0xFF7C3AED)),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
                child: const Text('Create Account',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() { _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }
}