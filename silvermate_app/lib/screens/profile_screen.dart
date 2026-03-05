import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Elder elder;
  const ProfileScreen({super.key, required this.elder});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _mood;
  bool    _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final s = await ApiService.adherenceStats(token, widget.elder.id);
      final m = await ApiService.moodSummary(token, widget.elder.id);
      setState(() { _stats = s; _mood = m; });
    } catch (_) {
      setState(() =>
        _error = 'No data yet — use the app to start seeing stats here.');
    }
    setState(() => _loading = false);
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2D1458),
        title: const Text('Logout',
          style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to logout?',
          style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
              style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout',
              style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await context.read<AuthProvider>().logout();
    context.read<ElderProvider>().clear();
    context.read<ReminderProvider>().clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.elder.name}'s Profile"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFFB57BFF)))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [

              // Elder info card
              _profileCard(),
              const SizedBox(height: 24),

              // Error / empty state
              if (_error != null)
                _emptyCard(_error!)
              else ...[

                // Adherence stats
                if (_stats != null) ...[
                  _sectionLabel('Medicine Adherence (Last 30 days)'),
                  const SizedBox(height: 12),
                  _adherenceCard(),
                  const SizedBox(height: 22),
                ],

                // Mood stats
                if (_mood != null &&
                    (_mood!['total_entries'] as int? ?? 0) > 0) ...[
                  _sectionLabel('Mood This Week'),
                  const SizedBox(height: 12),
                  _moodCard(),
                ],
              ],

              // Logout button at bottom
              const SizedBox(height: 32),
              OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side: const BorderSide(color: Color(0xFFEF4444)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
            ]),
          ),
    );
  }

  // ── Elder info card ───────────────────────────────────────────────────────
  Widget _profileCard() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF2D1458), Color(0xFF1E0A3C)]),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: const Color(0xFF7C3AED).withOpacity(0.35)),
    ),
    child: Row(children: [
      CircleAvatar(
        radius: 34,
        backgroundColor: const Color(0xFF7C3AED),
        child: Text(widget.elder.name[0].toUpperCase(),
          style: const TextStyle(color: Colors.white, fontSize: 28,
            fontWeight: FontWeight.bold)),
      ),
      const SizedBox(width: 18),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.elder.name,
            style: const TextStyle(color: Colors.white, fontSize: 20,
              fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (widget.elder.age != null)
            _infoRow(Icons.cake_outlined, 'Age: ${widget.elder.age}'),
          if (widget.elder.phoneNumber != null)
            _infoRow(Icons.phone_outlined, widget.elder.phoneNumber!),
          _infoRow(Icons.language,
            'Language: ${widget.elder.language.toUpperCase()}'),
        ],
      )),
    ]),
  );

  Widget _infoRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(children: [
      Icon(icon, color: Colors.white38, size: 13),
      const SizedBox(width: 6),
      Text(text,
        style: const TextStyle(color: Colors.white54, fontSize: 13)),
    ]),
  );

  // ── Section label ─────────────────────────────────────────────────────────
  Widget _sectionLabel(String t) => Align(
    alignment: Alignment.centerLeft,
    child: Text(t.toUpperCase(),
      style: const TextStyle(color: Color(0xFFB57BFF), fontSize: 12,
        fontWeight: FontWeight.w700, letterSpacing: 1)),
  );

  // ── Adherence card ────────────────────────────────────────────────────────
  Widget _adherenceCard() {
    final pct    = (_stats!['adherence_percent'] as num).toDouble();
    final taken  = _stats!['taken']  as int;
    final missed = _stats!['missed'] as int;
    final total  = _stats!['total']  as int;
    final color  = pct >= 80
      ? const Color(0xFF10B981)
      : pct >= 50
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1458),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${pct.toStringAsFixed(0)}%',
            style: TextStyle(color: color, fontSize: 46,
              fontWeight: FontWeight.bold)),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$taken taken',
              style: const TextStyle(color: Color(0xFF10B981),
                fontSize: 15, fontWeight: FontWeight.w600)),
            Text('$missed missed',
              style: TextStyle(color: Colors.red.shade400, fontSize: 14)),
            Text('$total total',
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          ]),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct / 100,
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 10,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          pct >= 80  ? '✅ Great adherence! Keep it up!'
            : pct >= 50 ? '⚠️ Could be better. Try not to miss doses.'
            : '❗ Low adherence. Please take medicines regularly.',
          style: TextStyle(color: color.withOpacity(0.9), fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }

  // ── Mood card ─────────────────────────────────────────────────────────────
  Widget _moodCard() {
    final entries  = _mood!['total_entries']  as int?    ?? 0;
    final dominant = _mood!['dominant_mood']  as String? ?? 'neutral';
    final avg      = (_mood!['avg_mood_score'] as num?)?.toDouble() ?? 0.0;
    final dist     = (_mood!['mood_distribution'] as Map?)
        ?.cast<String, dynamic>() ?? {};

    const emojis = {
      'happy':   '😊',
      'sad':     '😢',
      'anxious': '😟',
      'neutral': '😐',
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D1458),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF7C3AED).withOpacity(0.35)),
      ),
      child: Column(children: [
        Row(children: [
          Text(emojis[dominant] ?? '😐',
            style: const TextStyle(fontSize: 44)),
          const SizedBox(width: 16),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'Feeling ${dominant[0].toUpperCase()}${dominant.substring(1)}',
              style: const TextStyle(color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.bold)),
            Text('$entries entries this week',
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
            Text('Avg score: ${avg.toStringAsFixed(2)}',
              style: const TextStyle(color: Color(0xFFB57BFF), fontSize: 13)),
          ]),
        ]),
        if (dist.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(color: Colors.white12),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: dist.entries.map((e) => Column(children: [
              Text(emojis[e.key] ?? '😐',
                style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              Text('${e.value}x',
                style: const TextStyle(
                  color: Colors.white70, fontSize: 12)),
              Text(e.key,
                style: const TextStyle(
                  color: Colors.white38, fontSize: 11)),
            ])).toList(),
          ),
        ],
      ]),
    );
  }

  Widget _emptyCard(String msg) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white12),
    ),
    child: Row(children: [
      const Icon(Icons.info_outline_rounded,
        color: Colors.white38, size: 22),
      const SizedBox(width: 12),
      Expanded(child: Text(msg,
        style: const TextStyle(color: Colors.white54, fontSize: 14,
          height: 1.5))),
    ]),
  );
}