import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../models/reminder.dart';
import '../providers/reminder_provider.dart';
import '../services/tts_service.dart';

class ReminderScreen extends StatefulWidget {
  final Elder elder;
  const ReminderScreen({super.key, required this.elder});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReminderProvider>()
          .syncReminders(elderId: widget.elder.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReminderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.elder.name}'s Medicines"),
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: provider.reminders.length,
              itemBuilder: (_, index) {
                final reminder = provider.reminders[index];
                return ListTile(
                  title: Text(reminder.medicineName),
                  subtitle: Text(reminder.formattedTime),
                  trailing: IconButton(
                    icon: const Icon(Icons.volume_up),
                    onPressed: () {
                      TtsService.speak(reminder.speakMessage);
                    },
                  ),
                  onTap: () async {
                    await context.read<ReminderProvider>().logTaken(
                          elderId: widget.elder.id,
                          reminderId: reminder.id,
                        );
                  },
                );
              },
            ),
    );
  }
}