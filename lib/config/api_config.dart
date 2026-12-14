import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

/// URL base del backend Express.
/// Si se define --dart-define=API_BASE_URL, tendrá prioridad.
class ApiConfig {
  static String get baseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    if (override.isNotEmpty) return override;

    return 'http://localhost:8080';
  }

  static Uri uri(String path) {
    return Uri.parse('$baseUrl$path');
  }
}