import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.loading;
  String? _token;
  int?    _userId;
  String? _userName;

  AuthStatus get status   => _status;
  String?    get token    => _token;
  int?       get userId   => _userId;
  String?    get userName => _userName;
  bool       get loggedIn => _status == AuthStatus.authenticated;

  Future<void> init() async {
    _token    = await StorageService.getToken();
    _userId   = await StorageService.getUserId();
    _userName = await StorageService.getUserName();
    _status   = (_token != null && _userId != null)
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> register(String email, String password, String name) async {
    final d = await ApiService.register(email, password, name);
    await _persist(d);
  }

  Future<void> login(String email, String password) async {
    final d = await ApiService.login(email, password);
    await _persist(d);
  }

  Future<void> logout() async {
    await StorageService.clearAll();
    _token = null; _userId = null; _userName = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> _persist(Map<String, dynamic> d) async {
    // Validate response has required fields
    if (!d.containsKey('access_token') || !d.containsKey('user_id') || !d.containsKey('user_name')) {
      throw Exception('Invalid server response. Missing required fields.');
    }
    
    _token    = d['access_token'];
    _userId   = d['user_id'];
    _userName = d['user_name'];
    
    if (_token == null || _userId == null || _userName == null) {
      throw Exception('Invalid authentication data received.');
    }
    
    _status   = AuthStatus.authenticated;
    await StorageService.saveToken(_token!);
    await StorageService.saveUserInfo(userId: _userId!, userName: _userName!);
    notifyListeners();
  }
}