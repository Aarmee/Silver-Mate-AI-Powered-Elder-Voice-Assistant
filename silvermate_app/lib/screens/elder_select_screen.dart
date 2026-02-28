import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/elder_provider.dart';
import '../providers/reminder_provider.dart';
import '../models/elder.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class ElderSelectScreen extends StatefulWidget {
  const ElderSelectScreen({super.key});

  @override
  State<ElderSelectScreen> createState() => _ElderSelectScreenState();
}

class _ElderSelectScreenState extends State<ElderSelectScreen> {

  Future<void> _select(Elder elder) async {
    await context.read<ElderProvider>().selectElder(elder);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomeScreen(elder: elder),
      ),
    );
  }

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
    final ep = context.watch<ElderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Select Elder"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          )
        ],
      ),
      body: ep.loading
          ? const Center(child: CircularProgressIndicator())
          : ep.elders.isEmpty
              ? const Center(child: Text("No elders found"))
              : ListView.builder(
                  itemCount: ep.elders.length,
                  itemBuilder: (_, index) {
                    final elder = ep.elders[index];
                    return ListTile(
                      title: Text(elder.name),
                      subtitle: Text("Language: ${elder.language}"),
                      onTap: () => _select(elder),
                    );
                  },
                ),
    );
  }
}