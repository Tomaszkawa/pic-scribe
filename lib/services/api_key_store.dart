import 'package:shared_preferences/shared_preferences.dart';

class ApiKeyStore {
  static const _prefsKey = 'gemini_api_key';

  /// Optional compile-time key: `--dart-define=GEMINI_API_KEY=AIza...`
  static const compileTimeKey = String.fromEnvironment('GEMINI_API_KEY');

  Future<String?> load() async {
    if (compileTimeKey.isNotEmpty) return compileTimeKey;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    if (saved == null || saved.trim().isEmpty) return null;
    return saved.trim();
  }

  Future<void> save(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, key.trim());
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
