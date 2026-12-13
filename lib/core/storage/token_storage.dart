import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage({this._preferences});

  static const String _tokenKey = 'sehatyuk_auth_token_v1';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<String?> readToken() async {
    final SharedPreferences prefs = await _getPrefs();
    final String? token = prefs.getString(_tokenKey);
    if (token == null || token.trim().isEmpty) {
      return null;
    }
    return token;
  }

  Future<void> writeToken(String? token) async {
    final SharedPreferences prefs = await _getPrefs();
    if (token == null || token.trim().isEmpty) {
      await prefs.remove(_tokenKey);
      return;
    }
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    await writeToken(null);
  }
}
