import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class StorageService {
  static const _s = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true));

  static Future<void>    saveElderToken(String t) => _s.write(key: AppConfig.elderTokenKey, value: t);
  static Future<String?> getElderToken()           => _s.read(key: AppConfig.elderTokenKey);

  static Future<void> saveElderInfo({
    required int elderId, required String elderName,
    required String lang, required int caregiverId,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(AppConfig.elderIdKey,        elderId);
    await p.setString(AppConfig.elderNameKey,   elderName);
    await p.setString(AppConfig.elderLangKey,   lang);
    await p.setInt(AppConfig.elderCaregiverKey, caregiverId);
  }

  static Future<int?>    getElderId()     async => (await SharedPreferences.getInstance()).getInt(AppConfig.elderIdKey);
  static Future<String?> getElderName()   async => (await SharedPreferences.getInstance()).getString(AppConfig.elderNameKey);
  static Future<String?> getElderLang()   async => (await SharedPreferences.getInstance()).getString(AppConfig.elderLangKey);
  static Future<int?>    getCaregiverId() async => (await SharedPreferences.getInstance()).getInt(AppConfig.elderCaregiverKey);

  static Future<void>    saveToken(String t)  => _s.write(key: AppConfig.tokenKey, value: t);
  static Future<String?> getToken()            => _s.read(key: AppConfig.tokenKey);

  static Future<void> saveUserInfo({required int userId, required String userName}) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(AppConfig.userIdKey, userId);
    await p.setString(AppConfig.userNameKey, userName);
  }
  static Future<int?>    getUserId()   async => (await SharedPreferences.getInstance()).getInt(AppConfig.userIdKey);
  static Future<String?> getUserName() async => (await SharedPreferences.getInstance()).getString(AppConfig.userNameKey);

  static Future<void> clearAll() async {
    await _s.deleteAll();
    await (await SharedPreferences.getInstance()).clear();
  }
}
