import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

/// Tiny service locator: the server address and default language live here.
class Services {
  /// 10.0.2.2 is how the Android emulator reaches the laptop it runs on.
  static const defaultUrl = 'http://10.0.2.2:8000';

  static late SharedPreferences _prefs;
  static ApiService api = ApiService(defaultUrl);

  static String get baseUrl => _prefs.getString('base_url') ?? defaultUrl;
  static String get lang => _prefs.getString('lang') ?? 'en';

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    api = ApiService(baseUrl);
  }

  static Future<void> setBaseUrl(String url) async {
    var u = url.trim();
    if (u.isNotEmpty && !u.startsWith('http://') && !u.startsWith('https://')) u = 'http://$u';
    await _prefs.setString('base_url', u.isEmpty ? defaultUrl : u);
    api = ApiService(baseUrl);
  }

  static Future<void> setLang(String lang) => _prefs.setString('lang', lang);
}
