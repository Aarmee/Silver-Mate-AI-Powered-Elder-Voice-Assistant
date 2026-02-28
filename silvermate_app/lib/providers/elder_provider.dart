import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/elder.dart';

class ElderProvider extends ChangeNotifier {
  List<Elder> _elders = [];
  Elder? _current;
  bool _loading = false;

  List<Elder> get elders => _elders;
  Elder? get current => _current;
  bool get loading => _loading;

  Future<void> loadElders(String token) async {
    _loading = true;
    notifyListeners();

    try {
      _elders = await ApiService.getElders(token);

      final savedId = await StorageService.getElderId();
      if (savedId != null) {
        try {
          _current = _elders.firstWhere((e) => e.id == savedId);
        } catch (_) {
          _current = null;
        }
      }
    } catch (_) {
      _elders = [];
      _current = null;
    }

    _loading = false;
    notifyListeners();
  }

  Future<Elder> createElder(
    String token,
    String name,
    int? age,
    String? phone,
    String lang,
  ) async {
    final elder =
        await ApiService.createElder(token, name, age, phone, lang);

    _elders.add(elder);
    notifyListeners();
    return elder;
  }

  Future<void> selectElder(Elder elder) async {
    _current = elder;

    await StorageService.saveElderInfo(
      elderId: elder.id,
      elderName: elder.name,
    );

    notifyListeners();
  }

  void clear() {
    _elders = [];
    _current = null;
    notifyListeners();
  }
}