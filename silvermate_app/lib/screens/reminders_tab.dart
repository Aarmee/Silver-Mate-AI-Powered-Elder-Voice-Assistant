import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../models/reminder.dart';
import '../providers/reminder_provider.dart';
import '../services/tts_service.dart';
import '../widgets/app_theme.dart';

class RemindersTab extends StatefulWidget {
  final Elder elder;
  const RemindersTab({super.key, required this.elder});
  @override
  State<RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends State<RemindersTab> {
  final Set<int> _taken  = {};
  final Set<int> _missed = {};

  Future<void> _markTaken(Reminder r) async {
    await context.read<ReminderProvider>().logTaken(widget.elder.id, r.id);
    setState(() { _taken.add(r.id); _missed.remove(r.id); });
    await TtsService.speak(
      'Great job! ${r.medicineName} marked as taken. Well done, ${widget.elder.name}!',
      locale: widget.elder.ttsLocale);
  }

  Future<void> _markMissed(Reminder r) async {
    await context.read<ReminderProvider>().logMissed(widget.elder.id, r.id);
    setState(() { _missed.add(r.id); _taken.remove(r.id); });
  }

  @override
  Widget build(BuildContext context) {
    final p    = context.watch<ReminderProvider>();
    final now  = TimeOfDay.now();
    final done = _taken.length + _missed.length;

    return Container(
      color: AppColors.bg,
      child: SafeArea(
        child: p.loading
          ? const Center(child: CircularProgressIndicator(
              color: AppColors.teal, strokeWidth: 3))
          : CustomScrollView(slivers: [

            // ── Header ────────────────────────────────────────────────────
            SliverToBoxAdapter(child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Today's Medicines",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                        p.reminders.isEmpty
                          ? 'No reminders scheduled'
                          : 'Completed: $done/${p.reminders.length}',
                        style: const TextStyle(
                          color: Colors.white70, fontSize: 14)),
                    ]),
                  GestureDetector(
                    onTap: () =>
                      context.read<ReminderProvider>().sync(widget.elder.id),
                    child: Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3))),
                      child: const Icon(Icons.refresh_rounded,
                        color: Colors.white, size: 20))),
                ],
              ),
            )),

            // ── Progress pill ─────────────────────────────────────────────
            if (p.reminders.isNotEmpty)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: _ProgressCard(
                  total: p.reminders.length,
                  taken: _taken.length,
                  missed: _missed.length),
              )),

            // ── Empty state ───────────────────────────────────────────────
            if (p.reminders.isEmpty)
              SliverFillRemaining(child: _emptyState()),

            // ── Reminder cards ────────────────────────────────────────────
            if (p.reminders.isNotEmpty) ...[
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: const SmSectionLabel('Scheduled Reminders'),
              )),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(delegate: SliverChildBuilderDelegate(
                  (_, i) => _ReminderCard(
                    reminder: p.reminders[i],
                    elder: widget.elder,
                    isTaken: _taken.contains(p.reminders[i].id),
                    isMissed: _missed.contains(p.reminders[i].id),
                    onTaken: () => _markTaken(p.reminders[i]),
                    onMissed: () => _markMissed(p.reminders[i]),
                  ),
                  childCount: p.reminders.length)),
              ),
            ],
            const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
          ]),
      ),
    );
  }

  Widget _emptyState() => Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 100, height: 100,
        decoration: BoxDecoration(
          color: AppColors.tealXLight,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.borderTeal)),
        child: const Icon(Icons.medication_outlined,
          color: AppColors.teal, size: 50)),
      const SizedBox(height: 24),
      const Text('No medicines today',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      const Text(
        'Your caregiver hasn\'t set any\nmedicine reminders yet.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textMd,
          fontSize: 15, height: 1.6)),
    ],
  ));
}

// ── Progress summary card ─────────────────────────────────────────────────────
class _ProgressCard extends StatelessWidget {
  final int total, taken, missed;
  const _ProgressCard({
    required this.total, required this.taken, required this.missed});

  @override
  Widget build(BuildContext context) {
    final pct     = total > 0 ? taken / total : 0.0;
    final pending = total - taken - missed;
    final color   = pct >= 0.8
      ? AppColors.green : pct >= 0.5
      ? AppColors.amber  : AppColors.rose;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.tealXLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderTeal),
        boxShadow: [BoxShadow(
          color: AppColors.teal.withOpacity(0.12),
          blurRadius: 16, offset: const Offset(0, 6))]),
      child: Column(children: [
        Row(children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("Today's Progress",
              style: TextStyle(color: AppColors.tealDark, fontSize: 13,
                fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('${(pct * 100).toStringAsFixed(0)}% completed',
              style: const TextStyle(color: AppColors.textHi,
                fontSize: 24, fontWeight: FontWeight.w900)),
          ])),
          Row(children: [
            _stat('${taken}', 'Taken', AppColors.green),
            const SizedBox(width: 18),
            _stat('${missed}', 'Missed', AppColors.rose),
            const SizedBox(width: 18),
            _stat('${pending}', 'Left', AppColors.textMd),
          ]),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: AppColors.surface2,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8)),
      ]),
    );
  }

  Widget _stat(String val, String label, Color color) =>
    Column(children: [
      Text(val, style: TextStyle(color: color, fontSize: 20,
        fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: AppColors.textMd,
        fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
}

// ── Individual reminder card ──────────────────────────────────────────────────
class _ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final Elder    elder;
  final bool     isTaken;
  final bool     isMissed;
  final VoidCallback onTaken;
  final VoidCallback onMissed;

  const _ReminderCard({
    required this.reminder, required this.elder,
    required this.isTaken, required this.isMissed,
    required this.onTaken, required this.onMissed});

  @override
  Widget build(BuildContext context) {
    final Color statusColor = isTaken
      ? AppColors.green : isMissed ? AppColors.rose : AppColors.violetMd;
    final Gradient cardGrad = isTaken
      ? AppGradients.green : isMissed ? AppGradients.rose
      : AppGradients.card1;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface0,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(
          color: statusColor.withOpacity(0.08),
          blurRadius: 12, offset: const Offset(0, 4))]),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(children: [
          Row(children: [
            // Medicine icon
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15)),
              child: Icon(Icons.medication_rounded,
                color: statusColor, size: 28)),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reminder.medicineName,
                style: const TextStyle(color: AppColors.textHi,
                  fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.access_time_rounded,
                  color: AppColors.textLo, size: 14),
                const SizedBox(width: 4),
                Text(reminder.formattedTime,
                  style: const TextStyle(
                    color: AppColors.tealDark,
                    fontSize: 15, fontWeight: FontWeight.w700)),
              ]),
            ])),
            // TTS button
            GestureDetector(
              onTap: () => TtsService.speak(reminder.speakMessage,
                locale: elder.ttsLocale),
              child: Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: AppColors.tealXLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderTeal)),
                child: const Icon(Icons.volume_up_rounded,
                  color: AppColors.teal, size: 22))),
          ]),

          if (isTaken || isMissed) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: statusColor.withOpacity(0.3))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  isTaken ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: statusColor, size: 18),
                const SizedBox(width: 8),
                Text(
                  isTaken ? '✅  Medicine Taken' : '❌  Marked as Missed',
                  style: TextStyle(color: statusColor,
                    fontWeight: FontWeight.w700, fontSize: 14)),
              ])),
          ] else ...[
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: GestureDetector(
                onTap: onTaken,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppGradients.green,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(
                      color: AppColors.green.withOpacity(0.3),
                      blurRadius: 10, offset: const Offset(0, 4))]),
                  child: const Center(child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_rounded, color: Colors.white, size: 20),
                      SizedBox(width: 6),
                      Text('Taken', style: TextStyle(color: Colors.white,
                        fontSize: 16, fontWeight: FontWeight.w800)),
                    ]))))),
              const SizedBox(width: 10),
              Expanded(child: GestureDetector(
                onTap: onMissed,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.roseLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.rose.withOpacity(0.4))),
                  child: const Center(child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.close_rounded, color: AppColors.rose, size: 20),
                      SizedBox(width: 6),
                      Text('Missed', style: TextStyle(color: AppColors.rose,
                        fontSize: 16, fontWeight: FontWeight.w700)),
                    ]))))),
            ]),
          ],
        ]),
      ),
    );
  }
}
