import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/reminder.dart';

class ReminderProvider extends ChangeNotifier {
  List<Reminder> _reminders = [];
  bool    _loading = false;
  String? _error;

  List<Reminder> get reminders => _reminders;
  bool           get loading   => _loading;
  String?        get error     => _error;

  Future<void> sync(int elderId) async {
    _loading = true; _error = null; notifyListeners();
    try {
      _reminders = await ApiService.syncReminders(elderId);
    } catch (e) {
      _error = 'Could not load reminders. Check your connection.';
    }
    _loading = false; notifyListeners();
  }

  // Alias — some screens call syncReminders(elderId: x) instead of sync(x)
  Future<void> syncReminders({required int elderId}) => sync(elderId);

  Future<void> logTaken(int elderId, int reminderId) =>
    ApiService.logAdherence(elderId, reminderId, 'taken');

  Future<void> logMissed(int elderId, int reminderId) =>
    ApiService.logAdherence(elderId, reminderId, 'missed');

  void clear() { _reminders = []; notifyListeners(); }
}
