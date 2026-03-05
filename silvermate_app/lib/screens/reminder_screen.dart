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
  // Track local state for each reminder
  final Set<int> _taken  = {};
  final Set<int> _missed = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
      context.read<ReminderProvider>()
        .syncReminders(elderId: widget.elder.id));
  }

  Future<void> _markTaken(Reminder r) async {
    await context.read<ReminderProvider>()
      .logTaken(elderId: widget.elder.id, reminderId: r.id);
    setState(() { _taken.add(r.id); _missed.remove(r.id); });
    await TtsService.speak(
      'Great job! ${r.medicineName} marked as taken. Well done!',
      locale: widget.elder.ttsLocale,
    );
  }

  Future<void> _markMissed(Reminder r) async {
    await context.read<ReminderProvider>()
      .logMissed(elderId: widget.elder.id, reminderId: r.id);
    setState(() { _missed.add(r.id); _taken.remove(r.id); });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ReminderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.elder.name}'s Medicines"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () =>
              p.syncReminders(elderId: widget.elder.id),
          ),
        ],
      ),
      body: p.loading
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFFB57BFF)))
        : p.error != null
          ? _buildError(p.error!)
          : p.reminders.isEmpty
            ? _buildEmpty()
            : Column(children: [
                _buildSummaryBar(p.reminders.length),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: p.reminders.length,
                    itemBuilder: (_, i) => _buildCard(p.reminders[i]),
                  ),
                ),
              ]),
    );
  }

  // ── Summary bar at top ────────────────────────────────────────────────────
  Widget _buildSummaryBar(int total) {
    final done = _taken.length + _missed.length;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1458),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Expanded(child: _stat('Total', '$total', Colors.white54)),
        Expanded(child: _stat('Taken', '${_taken.length}',
          const Color(0xFF10B981))),
        Expanded(child: _stat('Missed', '${_missed.length}',
          const Color(0xFFEF4444))),
        Expanded(child: _stat('Pending',
          '${total - done}', const Color(0xFFB57BFF))),
      ]),
    );
  }

  Widget _stat(String label, String val, Color color) => Column(children: [
    Text(val, style: TextStyle(color: color, fontSize: 20,
      fontWeight: FontWeight.bold)),
    Text(label, style: const TextStyle(
      color: Colors.white38, fontSize: 11)),
  ]);

  // ── Reminder card ─────────────────────────────────────────────────────────
  Widget _buildCard(Reminder r) {
    final taken  = _taken.contains(r.id);
    final missed = _missed.contains(r.id);

    final bgColor = taken
      ? const Color(0xFF065F46).withOpacity(0.22)
      : missed
        ? const Color(0xFF7F1D1D).withOpacity(0.22)
        : const Color(0xFF2D1458);

    final borderColor = taken
      ? const Color(0xFF10B981)
      : missed
        ? const Color(0xFFEF4444)
        : const Color(0xFF7C3AED).withOpacity(0.35);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Medicine name + time + speak
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.medication_rounded,
                  color: Color(0xFFB57BFF), size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.medicineName,
                    style: const TextStyle(color: Colors.white, fontSize: 19,
                      fontWeight: FontWeight.bold)),
                  Row(children: [
                    const Icon(Icons.access_time_rounded,
                      color: Colors.white38, size: 13),
                    const SizedBox(width: 4),
                    Text(r.formattedTime,
                      style: const TextStyle(color: Color(0xFFB57BFF),
                        fontSize: 15, fontWeight: FontWeight.w600)),
                  ]),
                ],
              )),
              // Speak reminder aloud
              IconButton(
                onPressed: () => TtsService.speak(
                  r.speakMessage, locale: widget.elder.ttsLocale),
                icon: const Icon(Icons.volume_up_rounded,
                  color: Color(0xFFB57BFF), size: 26),
              ),
            ]),

            const SizedBox(height: 14),

            // Status badge OR action buttons
            if (taken || missed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: (taken
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444)).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: taken
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    taken
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                    color: taken
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    taken ? 'Medicine Taken ✅' : 'Marked as Missed',
                    style: TextStyle(
                      color: taken
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ]),
              )
            else
              // ── Taken / Missed buttons ────────────────────────────────
              Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _markTaken(r),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded, size: 20),
                    label: const Text('Taken',
                      style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      minimumSize: const Size(0, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _markMissed(r),
                    icon: const Icon(Icons.cancel_outlined, size: 20),
                    label: const Text('Missed',
                      style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      minimumSize: const Size(0, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ]),
          ]),
      ),
    );
  }

  Widget _buildEmpty() => Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(Icons.medication_outlined,
        color: Color(0xFFB57BFF), size: 80),
      const SizedBox(height: 18),
      const Text('No reminders for today',
        style: TextStyle(color: Colors.white, fontSize: 20,
          fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text(
        'Add reminders from the caregiver dashboard',
        style: TextStyle(color: Colors.white54),
        textAlign: TextAlign.center,
      ),
    ],
  ));

  Widget _buildError(String msg) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.wifi_off_rounded, color: Colors.red, size: 60),
        const SizedBox(height: 16),
        Text(msg,
          style: const TextStyle(color: Colors.red, fontSize: 16),
          textAlign: TextAlign.center),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () => context.read<ReminderProvider>()
            .syncReminders(elderId: widget.elder.id),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry'),
        ),
      ]),
  ));
}