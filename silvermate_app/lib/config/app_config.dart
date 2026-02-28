// lib/config/app_config.dart
// ── Change this IP when testing on real phone ─────────────────────────────
// Emulator  → use: http://10.0.2.2:8000
// Real phone → use: http://YOUR_LAPTOP_IP:8000
//              Find your laptop IP: run `ipconfig` in terminal
//              Look for "IPv4 Address" under your WiFi adapter

class AppConfig {
  // ── Backend URL ───────────────────────────────────────────────────────────
  static const String baseUrl = 'http://10.150.209.74:8000'; // Change this to your laptop's IP when using real phone
  // IMPORTANT: Change above to your laptop's WiFi IP when using real phone
  // Example:   static const String baseUrl = 'http://192.168.1.5:8000';

  static const String tokenKey     = 'sm_token';
  static const String userIdKey    = 'sm_uid';
  static const String userNameKey  = 'sm_uname';
  static const String elderIdKey   = 'sm_eid';
  static const String elderNameKey = 'sm_ename';
  static const String elderLangKey = 'sm_elang';

  // ── UI ────────────────────────────────────────────────────────────────────
  static const double elderFontSize   = 22.0;  // Large text for elders
  static const double elderButtonSize = 70.0;  // Large buttons for elders
}