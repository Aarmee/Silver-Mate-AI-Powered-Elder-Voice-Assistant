import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import '../widgets/sm_widgets.dart';
import 'elder_select_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool    _loading   = false;
  bool    _showPw    = false;
  String? _error;

  Future<void> _register() async {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    final conf  = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty || conf.isEmpty) {
      setState(() => _error = 'Please fill in all fields'); return;
    }
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address'); return;
    }
    if (pass.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters'); return;
    }
    if (pass != conf) {
      setState(() => _error = 'Passwords do not match'); return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      await context.read<AuthProvider>().register(email, pass, name);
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
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              const Icon(Icons.person_add_rounded,
                color: Color(0xFFB57BFF), size: 54),
              const SizedBox(height: 14),
              const Text('Register as Caregiver',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 24,
                  fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text("Manage your elder's health remotely",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 32),

              SmTextField(controller: _nameCtrl, label: 'Full Name',
                icon: Icons.person_outline),
              const SizedBox(height: 14),
              SmTextField(controller: _emailCtrl, label: 'Email Address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 14),
              TextField(
                controller: _passCtrl, obscureText: !_showPw,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Min 8 characters',
                  hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                  prefixIcon: const Icon(Icons.lock_outline,
                    color: Color(0xFFB57BFF)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _showPw ? Icons.visibility_off : Icons.visibility,
                      color: Colors.white38, size: 20),
                    onPressed: () => setState(() => _showPw = !_showPw)),
                ),
              ),
              const SizedBox(height: 14),
              SmTextField(controller: _confirmCtrl, label: 'Confirm Password',
                icon: Icons.lock_outline, obscure: true),
              const SizedBox(height: 18),

              if (_error != null) ...[
                SmErrorBanner(_error!), const SizedBox(height: 14),
              ],

              SmButton(label: 'Create Account',
                icon: Icons.check_circle_outline_rounded,
                loading: _loading, onTap: _register),
              const SizedBox(height: 22),

              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('Already have an account? ',
                  style: TextStyle(color: Colors.white54, fontSize: 14)),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text('Sign In',
                    style: TextStyle(color: Color(0xFFB57BFF),
                      fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }
}