import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status      = AuthStatus.loading;
  String?    _elderToken;
  int?       _elderId;
  String?    _elderName;
  String?    _elderLang;
  int?       _caregiverId;

  AuthStatus get status      => _status;
  String?    get elderToken  => _elderToken;
  int?       get elderId     => _elderId;
  String?    get elderName   => _elderName;
  String?    get elderLang   => _elderLang ?? 'hi';
  int?       get caregiverId => _caregiverId;
  bool       get loggedIn    => _status == AuthStatus.authenticated;

  Future<void> init() async {
    _elderToken  = await StorageService.getElderToken();
    _elderId     = await StorageService.getElderId();
    _elderName   = await StorageService.getElderName();
    _elderLang   = await StorageService.getElderLang();
    _caregiverId = await StorageService.getCaregiverId();
    _status = (_elderToken != null && _elderId != null)
        ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> elderLogin(String username, String password) async {
    final d = await ApiService.elderLogin(username, password);
    await _persist(d);
  }

  Future<void> logout() async {
    await StorageService.clearAll();
    _elderToken = null; _elderId = null;
    _elderName  = null; _elderLang = null; _caregiverId = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> _persist(Map<String, dynamic> d) async {
    _elderToken  = d['access_token'];
    _elderId     = d['elder_id'];
    _elderName   = d['elder_name'];
    _elderLang   = d['language'] ?? 'hi';
    _caregiverId = d['caregiver_id'];
    _status      = AuthStatus.authenticated;
    await StorageService.saveElderToken(_elderToken!);
    await StorageService.saveElderInfo(
      elderId: _elderId!, elderName: _elderName!,
      lang: _elderLang!, caregiverId: _caregiverId ?? 0);
    notifyListeners();
  }
}
