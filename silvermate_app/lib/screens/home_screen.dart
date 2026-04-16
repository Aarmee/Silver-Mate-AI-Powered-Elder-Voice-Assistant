// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/elder.dart';
import '../providers/reminder_provider.dart';
import '../services/background_service_simple.dart';
import '../services/api_service.dart';
import '../services/tts_service.dart';
import 'reminder_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';
import 'reminder_call_screen.dart';

class HomeScreen extends StatefulWidget {
  final Elder elder;
  const HomeScreen({super.key, required this.elder});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _sosSending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Sync reminders
      context.read<ReminderProvider>()
          .syncReminders(elderId: widget.elder.id);
      // Save context for background reminder service
      SimpleReminderService.saveContext(
        elderId:   widget.elder.id,
        elderName: widget.elder.name,
        elderLang: widget.elder.language,
        baseUrl:   AppConfig.baseUrl,
      );
      _greet();
    });
  }

  Future<void> _greet() async {
    final hour     = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    await TtsService.speak(
      '$greeting ${widget.elder.name}. How are you today?',
      locale: widget.elder.ttsLocale,
    );
  }

  Future<void> _triggerSos() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('🚨 Send SOS Alert?',
            style: TextStyle(color: Colors.white, fontSize: 20)),
        content: const Text(
          'This will immediately send an emergency alert email to your caregiver.',
          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send SOS', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _sosSending = true);
    try {
      await ApiService.sendSos(widget.elder.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ SOS alert sent to your caregiver!'),
            backgroundColor: Colors.red,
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
          SnackBar(content: Text('Failed to send SOS: $e'),
              backgroundColor: Colors.orange),
        );
      }
    } finally {
      if (mounted) setState(() => _sosSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderProvider>().reminders;

    return Scaffold(
      appBar: AppBar(
        title: Text('Silver-Mate — ${widget.elder.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_rounded),
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(elder: widget.elder))),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),

            // Reminders count banner
            if (reminders.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF7C3AED).withOpacity(0.4)),
                ),
                child: Row(children: [
                  const Icon(Icons.medication_rounded,
                    color: Color(0xFFB57BFF), size: 22),
                  const SizedBox(width: 10),
                  Text(
                    '${reminders.length} medicine reminder${reminders.length > 1 ? "s" : ""} today',
                    style: const TextStyle(
                      color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.w600)),
                ]),
              ),

            const SizedBox(height: 16),

            // Medicines button
            _HomeBtn(
              icon: Icons.medication_rounded,
              label: "Today's Medicines",
              color: const Color(0xFF7C3AED),
              onTap: () => Navigator.push(context,
                MaterialPageRoute(
                  builder: (_) => ReminderScreen(elder: widget.elder))),
            ),
            const SizedBox(height: 16),

            // Journal button
            _HomeBtn(
              icon: Icons.mic_rounded,
              label: 'Talk to Assistant',
              color: const Color(0xFF059669),
              onTap: () => Navigator.push(context,
                MaterialPageRoute(
                  builder: (_) => JournalScreen(elder: widget.elder))),
            ),
            const SizedBox(height: 16),

            // Profile button
            _HomeBtn(
              icon: Icons.bar_chart_rounded,
              label: 'My Profile & Stats',
              color: const Color(0xFFD97706),
              onTap: () => Navigator.push(context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(elder: widget.elder))),
            ),
            const SizedBox(height: 24),

            // SOS Button
            SizedBox(
              height: 72,
              child: ElevatedButton(
                onPressed: _sosSending ? null : _triggerSos,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  elevation: 10,
                  shadowColor: const Color(0xFFDC2626).withOpacity(0.6),
                ),
                child: _sosSending
                    ? const SizedBox(
                        width: 28, height: 28,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sos_rounded, size: 32),
                          SizedBox(width: 12),
                          Text('SOS — Emergency Alert',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _HomeBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;
  const _HomeBtn({
    required this.icon, required this.label,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
          elevation: 8,
          shadowColor: color.withOpacity(0.5),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 30),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}