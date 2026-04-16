import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/elder.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import 'login_screen.dart';

class ProfileTab extends StatefulWidget {
  final Elder elder;
  const ProfileTab({super.key, required this.elder});
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _mood;
  bool    _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = context.read<AuthProvider>().elderToken ?? '';
      final s = await ApiService.adherenceStats(token, widget.elder.id);
      final m = await ApiService.moodSummary(token,    widget.elder.id);
      if (mounted) setState(() { _stats = s; _mood = m; });
    } catch (_) {
      if (mounted) setState(() =>
        _error = 'No data yet. Use the app to build your stats.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        child: _loading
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
                  const Text('My Profile',
                    style: TextStyle(color: Colors.white,
                      fontSize: 26, fontWeight: FontWeight.w900)),
                  GestureDetector(
                    onTap: _load,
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

            // ── Profile hero card ─────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface0,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.borderTeal),
                  boxShadow: [BoxShadow(
                    color: AppColors.teal.withOpacity(0.1),
                    blurRadius: 20, offset: const Offset(0, 8))]),
                child: Row(children: [
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      gradient: AppGradients.teal,
                      shape: BoxShape.circle),
                    child: Center(child: Text(
                      widget.elder.name[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white,
                        fontSize: 30, fontWeight: FontWeight.w900)))),
                  const SizedBox(width: 18),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Text(widget.elder.name,
                      style: const TextStyle(color: AppColors.textHi,
                        fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    if (widget.elder.age != null)
                      _infoRow(Icons.cake_outlined,
                        '${widget.elder.age} years old'),
                    if (widget.elder.phoneNumber != null)
                      _infoRow(Icons.phone_outlined,
                        widget.elder.phoneNumber!),
                    _infoRow(Icons.language_rounded,
                      widget.elder.languageName),
                  ])),
                ]),
              ),
            )),

            // ── Stats heading ─────────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: const SmSectionLabel('This Week\'s Stats'),
            )),

            // ── No data state ─────────────────────────────────────────────
            if (_error != null)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SmCard(
                  child: Center(child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMd,
                      fontSize: 15, height: 1.6)))),
              )),

            // ── Adherence card ────────────────────────────────────────────
            if (_stats != null)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: _AdherenceCard(stats: _stats!),
              )),

            // ── Mood card ─────────────────────────────────────────────────
            if (_mood != null && (_mood!['total_entries'] ?? 0) > 0)
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: _MoodCard(mood: _mood!),
              )),

            // ── Sign out button ───────────────────────────────────────────
            SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: GestureDetector(
                onTap: () => _logout(context),
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.rose.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.rose.withOpacity(0.35))),
                  child: Center(child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded,
                        color: AppColors.rose, size: 20),
                      const SizedBox(width: 10),
                      Text('Sign Out',
                        style: TextStyle(color: AppColors.rose,
                          fontSize: 17, fontWeight: FontWeight.w800)),
                    ],
                  )),
                ),
              ),
            )),
            const SliverPadding(padding: EdgeInsets.only(bottom: 28)),
          ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(children: [
      Icon(icon, color: AppColors.teal, size: 13),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(
        color: AppColors.textMd, fontSize: 13,
        fontWeight: FontWeight.w600)),
    ]),
  );

  void _logout(BuildContext context) {
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20)),
      title: const Text('Sign Out',
        style: TextStyle(color: AppColors.textHi,
          fontSize: 20, fontWeight: FontWeight.w800)),
      content: const Text('Are you sure?',
        style: TextStyle(color: AppColors.textMd, fontSize: 15)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context),
          child: const Text('Cancel',
            style: TextStyle(color: AppColors.textMd))),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            await context.read<AuthProvider>().logout();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false);
            }
          },
          child: const Text('Sign Out',
            style: TextStyle(color: AppColors.rose,
              fontWeight: FontWeight.w800))),
      ],
    ));
  }
}

// ── Adherence card ────────────────────────────────────────────────────────────
class _AdherenceCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _AdherenceCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final pct    = (stats['adherence_percent'] as num).toDouble();
    final taken  = stats['taken']  as int;
    final missed = stats['missed'] as int;
    final total  = stats['total']  as int;
    final color  = pct >= 80 ? AppColors.green
      : pct >= 50 ? AppColors.amber : AppColors.rose;
    final grad   = pct >= 80 ? AppGradients.green
      : pct >= 50 ? AppGradients.amber : AppGradients.rose;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppGradients.card1,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withOpacity(0.35))),
      child: Column(children: [
        Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.medication_rounded,
              color: color, size: 26)),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Medicine Adherence',
              style: TextStyle(color: AppColors.textMd,
                fontSize: 13, fontWeight: FontWeight.w700)),
            Text('${pct.toStringAsFixed(0)}%',
              style: TextStyle(color: color,
                fontSize: 30, fontWeight: FontWeight.w900)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            _pill('$taken taken',  AppColors.green),
            const SizedBox(height: 6),
            _pill('$missed missed', AppColors.rose),
            const SizedBox(height: 6),
            _pill('$total total',   AppColors.textMd),
          ]),
        ]),
        const SizedBox(height: 16),
        ClipRRect(borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: pct / 100,
            backgroundColor: AppColors.surface2,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 10)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12)),
          child: Text(
            pct >= 80 ? '✅  Excellent adherence this week!'
              : pct >= 50 ? '⚠️  Can improve — try not to miss doses.'
              : '❗  Low adherence — please take medicines regularly.',
            style: TextStyle(color: color, fontSize: 13,
              fontWeight: FontWeight.w600, height: 1.4),
            textAlign: TextAlign.center)),
      ]),
    );
  }

  Widget _pill(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.3))),
    child: Text(text, style: TextStyle(
      color: color, fontSize: 12, fontWeight: FontWeight.w700)));
}

// ── Mood card ─────────────────────────────────────────────────────────────────
class _MoodCard extends StatelessWidget {
  final Map<String, dynamic> mood;
  const _MoodCard({required this.mood});

  @override
  Widget build(BuildContext context) {
    final entries  = mood['total_entries'] as int? ?? 0;
    final dominant = mood['dominant_mood'] as String? ?? 'neutral';
    final avg      = (mood['avg_mood_score'] as num?)?.toDouble() ?? 0.0;
    final dist     = (mood['mood_distribution'] as Map?)
      ?.cast<String, dynamic>() ?? {};
    const emojis = {
      'happy':'😊', 'sad':'😢', 'anxious':'😟', 'neutral':'😐'};
    const colors = {
      'happy':   AppColors.green,
      'sad':     AppColors.rose,
      'anxious': AppColors.amber,
      'neutral': AppColors.violetLt,
    };
    final dc = colors[dominant] ?? AppColors.violetLt;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppGradients.card1,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border)),
      child: Column(children: [
        Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: dc.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text(emojis[dominant] ?? '😐',
              style: const TextStyle(fontSize: 24)))),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Mood This Week',
              style: TextStyle(color: AppColors.textMd,
                fontSize: 13, fontWeight: FontWeight.w700)),
            Text(
              '${dominant[0].toUpperCase()}${dominant.substring(1)}',
              style: TextStyle(color: dc,
                fontSize: 22, fontWeight: FontWeight.w900)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$entries sessions',
              style: const TextStyle(color: AppColors.textMd,
                fontSize: 13, fontWeight: FontWeight.w700)),
            Text('avg ${avg.toStringAsFixed(2)}',
              style: const TextStyle(color: AppColors.violetLt,
                fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ]),
        if (dist.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: dist.entries.map((e) {
              final c = colors[e.key] ?? AppColors.violetLt;
              return Column(children: [
                Text(emojis[e.key] ?? '😐',
                  style: const TextStyle(fontSize: 28)),
                const SizedBox(height: 4),
                Text('${e.value}x', style: TextStyle(
                  color: c, fontSize: 14,
                  fontWeight: FontWeight.w800)),
                Text(e.key, style: const TextStyle(
                  color: AppColors.textLo,
                  fontSize: 11, fontWeight: FontWeight.w600)),
              ]);
            }).toList()),
        ],
      ]),
    );
  }
}
