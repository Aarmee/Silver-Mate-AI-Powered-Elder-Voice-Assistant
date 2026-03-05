import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import 'login_screen.dart';
import 'elder_select_screen.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    
    try {
      await auth.init();
      if (!mounted) return;

      if (!auth.loggedIn) { 
        _go(const LoginScreen()); 
        return; 
      }

      final ep = context.read<ElderProvider>();
      
      try {
        await ep.loadElders(auth.token!);
      } catch (e) {
        // If loading elders fails, logout and go to login
        if (mounted) {
          await auth.logout();
          _go(const LoginScreen());
          return;
        }
      }
      
      if (!mounted) return;

      if (ep.current != null) {
        _go(HomeScreen(elder: ep.current!));
      } else {
        _go(const ElderSelectScreen());
      }
    } catch (e) {
      // If anything fails, go to login
      if (mounted) {
        _go(const LoginScreen());
      }
    }
  }

  void _go(Widget w) => Navigator.pushReplacement(context,
    PageRouteBuilder(
      pageBuilder: (_, __, ___) => w,
      transitionsBuilder: (_, a, __, child) =>
        FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fade,
        child: Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFFB57BFF)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(
                  color: const Color(0xFF7C3AED).withOpacity(0.5),
                  blurRadius: 32, spreadRadius: 6)],
              ),
              child: const Icon(Icons.favorite_rounded,
                color: Colors.white, size: 52),
            ),
            const SizedBox(height: 24),
            const Text('Silver-Mate',
              style: TextStyle(color: Colors.white, fontSize: 34,
                fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            const Text('Your caring companion',
              style: TextStyle(color: Color(0xFFB57BFF), fontSize: 16)),
            const SizedBox(height: 56),
            const SizedBox(width: 34, height: 34,
              child: CircularProgressIndicator(
                color: Color(0xFFB57BFF), strokeWidth: 3)),
          ],
        )),
      ),
    );
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}