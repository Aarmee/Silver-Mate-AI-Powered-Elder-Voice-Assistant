// lib/services/storage_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class StorageService {
  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // ── Token (secure) ────────────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    await _secure.write(key: AppConfig.tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _secure.read(key: AppConfig.tokenKey);
  }

  static Future<void> deleteToken() async {
    await _secure.delete(key: AppConfig.tokenKey);
  }

  // ── User info (shared prefs) ──────────────────────────────────────────────
  static Future<void> saveUserInfo({
    required int userId,
    required String userName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConfig.userIdKey, userId);
    await prefs.setString(AppConfig.userNameKey, userName);
  }

  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(AppConfig.userIdKey);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConfig.userNameKey);
  }

  // ── Elder info (shared prefs) ─────────────────────────────────────────────
  static Future<void> saveElderInfo({
    required int elderId,
    required String elderName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConfig.elderIdKey, elderId);
    await prefs.setString(AppConfig.elderNameKey, elderName);
  }

  static Future<int?> getElderId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(AppConfig.elderIdKey);
  }

  static Future<String?> getElderName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConfig.elderNameKey);
  }

  // ── Clear all on logout ───────────────────────────────────────────────────
  static Future<void> clearAll() async {
    await _secure.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ── Check if logged in ────────────────────────────────────────────────────
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}