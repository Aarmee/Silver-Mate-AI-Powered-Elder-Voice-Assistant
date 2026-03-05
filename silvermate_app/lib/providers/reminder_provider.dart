import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/reminder.dart';

class ReminderProvider extends ChangeNotifier {
  List<Reminder> _reminders = [];
  bool _loading = false;
  String? _error;

  List<Reminder> get reminders => _reminders;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> syncReminders({required int elderId}) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _reminders = await ApiService.syncReminders(elderId);
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> logTaken({
    required int elderId,
    required int reminderId,
  }) async {
    await ApiService.logAdherence(elderId, reminderId, "taken");
  }

  Future<void> logMissed({
    required int elderId,
    required int reminderId,
  }) async {
    await ApiService.logAdherence(elderId, reminderId, "missed");
  }

  void clear() {
    _reminders = [];
    notifyListeners();
  }
}