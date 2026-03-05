import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import '../providers/reminder_provider.dart';
import '../models/elder.dart';
import '../widgets/sm_widgets.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class ElderSelectScreen extends StatefulWidget {
  const ElderSelectScreen({super.key});

  @override
  State<ElderSelectScreen> createState() => _ElderSelectScreenState();
}

class _ElderSelectScreenState extends State<ElderSelectScreen> {
  // Add Elder form controllers
  final _nameCtrl  = TextEditingController();
  final _ageCtrl   = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _lang   = 'en';
  bool   _adding = false;

  // ── Select an elder and go to HomeScreen ──────────────────────────────────
  Future<void> _select(Elder elder) async {
    await context.read<ElderProvider>().selectElder(elder);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(elder: elder)),
    );
  }

  // ── Create new elder via API ──────────────────────────────────────────────
  Future<void> _addElder() async {
    if (_nameCtrl.text.trim().isEmpty) return;

    final token = context.read<AuthProvider>().token!;
    setState(() => _adding = true);

    final startTime = DateTime.now();
    print('🕐 Starting elder creation...');

    try {
      final elder = await context.read<ElderProvider>().createElder(
        token,
        _nameCtrl.text.trim(),
        int.tryParse(_ageCtrl.text),
        _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        _lang,
      );
      
      final duration = DateTime.now().difference(startTime);
      print('✅ Elder created in ${duration.inMilliseconds}ms');
      
      if (!mounted) return;
      Navigator.pop(context); // close sheet
      _nameCtrl.clear(); _ageCtrl.clear(); _phoneCtrl.clear();
      await _select(elder); // go straight to home
    } catch (e) {
      final duration = DateTime.now().difference(startTime);
      print('❌ Elder creation failed after ${duration.inMilliseconds}ms: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  // ── Bottom sheet to add elder ─────────────────────────────────────────────
  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2D1458),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle bar
            Container(width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),

            const Text('Add Elder Profile',
              style: TextStyle(color: Colors.white, fontSize: 20,
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Enter the elder\'s details below',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 24),

            // Name (required)
            SmTextField(controller: _nameCtrl, label: 'Full Name *',
              icon: Icons.person_outline),
            const SizedBox(height: 12),

            // Age + Phone in a row
            Row(children: [
              Expanded(child: SmTextField(controller: _ageCtrl,
                label: 'Age', icon: Icons.cake_outlined,
                keyboardType: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: SmTextField(controller: _phoneCtrl,
                label: 'Phone', icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone)),
            ]),
            const SizedBox(height: 12),

            // Language dropdown
            DropdownButtonFormField<String>(
              value: _lang,
              dropdownColor: const Color(0xFF2D1458),
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                labelText: 'Language',
                labelStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(Icons.language,
                  color: Color(0xFFB57BFF)),
                filled: true,
                fillColor: Colors.white.withOpacity(0.07),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF7C3AED), width: 2)),
              ),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'hi', child: Text('Hindi (हिंदी)')),
                DropdownMenuItem(value: 'mr', child: Text('Marathi (मराठी)')),
                DropdownMenuItem(value: 'gu', child: Text('Gujarati (ગુજરાતી)')),
                DropdownMenuItem(value: 'ta', child: Text('Tamil (தமிழ்)')),
                DropdownMenuItem(value: 'te', child: Text('Telugu (తెలుగు)')),
              ],
              onChanged: (v) => setS(() => _lang = v ?? 'en'),
            ),
            const SizedBox(height: 20),

            SmButton(
              label: 'Add Elder',
              icon: Icons.person_add_rounded,
              loading: _adding,
              onTap: _addElder,
            ),
          ]),
        ),
      ),
    );
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    context.read<ElderProvider>().clear();
    context.read<ReminderProvider>().clear();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ep   = context.watch<ElderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hello, ${auth.userName ?? "Caregiver"} 👋',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const Text('Select elder profile',
            style: TextStyle(fontSize: 12, color: Colors.white54,
              fontWeight: FontWeight.normal)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),

      // ── FAB to add elder ──────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        backgroundColor: const Color(0xFF7C3AED),
        icon:  const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Add Elder',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),

      body: ep.loading
        ? const Center(
            child: CircularProgressIndicator(color: Color(0xFFB57BFF)))
        : ep.elders.isEmpty
          ? _buildEmpty()
          : _buildList(ep.elders),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmpty() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF7C3AED).withOpacity(0.12),
          ),
          child: const Icon(Icons.elderly_rounded,
            color: Color(0xFFB57BFF), size: 52),
        ),
        const SizedBox(height: 22),
        const Text('No elder profiles yet',
          style: TextStyle(color: Colors.white, fontSize: 22,
            fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Text(
          'Tap "Add Elder" below to create your first elder profile and get started.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.5)),
        const SizedBox(height: 32),
        // Inline add button for discoverability
        ElevatedButton.icon(
          onPressed: _showAddSheet,
          icon: const Icon(Icons.person_add_rounded),
          label: const Text('Add Your First Elder'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7C3AED),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14))),
        ),
      ]),
    ));
  }

  // ── Elder list ────────────────────────────────────────────────────────────
  Widget _buildList(List<Elder> elders) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: elders.length,
      itemBuilder: (_, i) {
        final e = elders[i];
        return GestureDetector(
          onTap: () => _select(e),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2D1458),
                  const Color(0xFF7C3AED).withOpacity(0.2),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF7C3AED).withOpacity(0.35)),
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF7C3AED),
                child: Text(e.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 22,
                    fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name,
                    style: const TextStyle(color: Colors.white, fontSize: 20,
                      fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(children: [
                    if (e.age != null) ...[
                      const Icon(Icons.cake_outlined,
                        color: Colors.white38, size: 13),
                      const SizedBox(width: 4),
                      Text('${e.age} yrs',
                        style: const TextStyle(
                          color: Colors.white54, fontSize: 13)),
                      const SizedBox(width: 12),
                    ],
                    const Icon(Icons.language,
                      color: Colors.white38, size: 13),
                    const SizedBox(width: 4),
                    Text(e.language.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white54, fontSize: 13)),
                  ]),
                ],
              )),
              const Icon(Icons.arrow_forward_ios_rounded,
                color: Color(0xFFB57BFF), size: 16),
            ]),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _ageCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }
}