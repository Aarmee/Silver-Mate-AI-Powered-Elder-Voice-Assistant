import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../providers/reminder_provider.dart';
import '../services/tts_service.dart';
import 'reminder_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final Elder elder;
  const HomeScreen({super.key, required this.elder});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReminderProvider>()
          .syncReminders(elderId: widget.elder.id);
      _greet();
    });
  }

  Future<void> _greet() async {
    final hour = DateTime.now().hour;
    final greeting =
        hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : "Good evening";

    await TtsService.speak(
      "$greeting ${widget.elder.name}. How are you today?",
    );
  }

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderProvider>().reminders;

    return Scaffold(
      appBar: AppBar(
        title: Text("Welcome ${widget.elder.name}"),
      ),
      body: Column(
        children: [
          if (reminders.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                "${reminders.length} reminders today",
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReminderScreen(elder: widget.elder),
              ),
            ),
            child: const Text("View Medicines"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JournalScreen(elder: widget.elder),
              ),
            ),
            child: const Text("Talk to Assistant"),
          ),
        ],
      ),
    );
  }
}