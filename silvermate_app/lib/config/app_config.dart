class AppConfig {
  // Emulator : http://10.0.2.2:8000
  // Real phone: run get_pc_ip.ps1 to find your PC's current WiFi IP
  static const String baseUrl = 'http://10.85.22.74:8000';

  static const String elderTokenKey    = 'sm_elder_token';
  static const String elderIdKey       = 'sm_eid';
  static const String elderNameKey     = 'sm_ename';
  static const String elderLangKey     = 'sm_elang';
  static const String elderCaregiverKey= 'sm_caregiver_id';
  static const String tokenKey         = 'sm_token';
  static const String userIdKey        = 'sm_uid';
  static const String userNameKey      = 'sm_uname';
}
