import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  const AppConfig._();

  static const String defaultApiBaseUrl = 'http://127.0.0.1:8000/api/v1';

  static String get apiBaseUrl {
    const String envDefine = String.fromEnvironment('API_BASE_URL');
    if (envDefine.isNotEmpty) {
      return _normalizeBaseUrl(envDefine);
    }

    if (dotenv.isInitialized) {
      final String? fromDotEnv = dotenv.env['API_BASE_URL'];
      if (fromDotEnv != null && fromDotEnv.trim().isNotEmpty) {
        return _normalizeBaseUrl(fromDotEnv);
      }
    }

    return defaultApiBaseUrl;
  }

  static String _normalizeBaseUrl(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
