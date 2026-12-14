import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cliente HTTP centralizado para todas las peticiones a la API
class ApiClient {
  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'refresh_token';
  static String? _token;
  static String? _refreshToken;
  static bool _isRefreshing = false;

  /// Obtiene el token almacenado
  static Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    return _token;
  }

  /// Obtiene el refresh token almacenado
  static Future<String?> getRefreshToken() async {
    if (_refreshToken != null) return _refreshToken;
    final prefs = await SharedPreferences.getInstance();
    _refreshToken = prefs.getString(_refreshTokenKey);
    return _refreshToken;
  }

  /// Guarda el token
  static Future<void> setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Guarda el refresh token
  static Future<void> setRefreshToken(String refreshToken) async {
    _refreshToken = refreshToken;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refreshTokenKey, refreshToken);
  }

  /// Limpia el token (logout)
  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// Limpia el refresh token
  static Future<void> clearRefreshToken() async {
    _refreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_refreshTokenKey);
  }

  /// Intenta renovar el access token usando el refresh token.
  /// Retorna `true` si la renovación fue exitosa.
  static Future<bool> tryRefreshToken() async {
    if (_isRefreshing) return false;
    _isRefreshing = true;
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }

      final uri = ApiConfig.uri('/api/auth/refresh');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newAccessToken = data['accessToken'] as String? ??
            (data['data'] as Map<String, dynamic>?)?['accessToken'] as String?;

        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          await setToken(newAccessToken);
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  /// Headers por defecto
  static Future<Map<String, String>> _getHeaders({bool includeAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (includeAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// Ejecuta una petición autenticada con reintento automático si el token expiró.
  /// Si la primera petición devuelve 401, intenta renovar el access token
  /// usando el refresh token y reintenta la petición original UNA sola vez.
  static Future<ApiResponse> _executeWithAuthRetry(
    Future<http.Response> Function() request,
  ) async {
    final response = await request();
    if (response.statusCode != 401) {
      return _handleResponse(response);
    }

    // Token expirado → intentar refrescar
    final refreshed = await tryRefreshToken();
    if (!refreshed) {
      // No se pudo renovar → devolver el 401 original (el llamador decide)
      return _handleResponse(response);
    }

    // Reintentar con el nuevo token
    final retryResponse = await request();
    return _handleResponse(retryResponse);
  }

  /// GET request
  static Future<ApiResponse> get(
    String path, {
    bool requireAuth = false,
    Map<String, String>? queryParameters,
  }) async {
    try {
      var uri = ApiConfig.uri(path);
      if (queryParameters != null && queryParameters.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParameters);
      }

      Future<http.Response> doRequest() async {
        final headers = await _getHeaders(includeAuth: requireAuth);
        return http.get(uri, headers: headers).timeout(const Duration(seconds: 30));
      }

      if (requireAuth) {
        return _executeWithAuthRetry(doRequest);
      }
      return _handleResponse(await doRequest());
    } catch (e) {
      return ApiResponse.error('Error en solicitud GET: $e');
    }
  }

  /// POST request
  static Future<ApiResponse> post(
    String path, {
    required Map<String, dynamic> body,
    bool requireAuth = false,
  }) async {
    try {
      final uri = ApiConfig.uri(path);

      Future<http.Response> doRequest() async {
        final headers = await _getHeaders(includeAuth: requireAuth);
        return http.post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 30));
      }

      if (requireAuth) {
        return _executeWithAuthRetry(doRequest);
      }
      return _handleResponse(await doRequest());
    } catch (e) {
      return ApiResponse.error('Error en solicitud POST: $e');
    }
  }

  /// PATCH request
  static Future<ApiResponse> patch(
    String path, {
    required Map<String, dynamic> body,
    bool requireAuth = false,
  }) async {
    try {
      final uri = ApiConfig.uri(path);

      Future<http.Response> doRequest() async {
        final headers = await _getHeaders(includeAuth: requireAuth);
        return http.patch(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 30));
      }

      if (requireAuth) {
        return _executeWithAuthRetry(doRequest);
      }
      return _handleResponse(await doRequest());
    } catch (e) {
      return ApiResponse.error('Error en solicitud PATCH: $e');
    }
  }

  /// PUT request
  static Future<ApiResponse> put(
    String path, {
    required Map<String, dynamic> body,
    bool requireAuth = false,
  }) async {
    try {
      final uri = ApiConfig.uri(path);

      Future<http.Response> doRequest() async {
        final headers = await _getHeaders(includeAuth: requireAuth);
        return http.put(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 30));
      }

      if (requireAuth) {
        return _executeWithAuthRetry(doRequest);
      }
      return _handleResponse(await doRequest());
    } catch (e) {
      return ApiResponse.error('Error en solicitud PUT: $e');
    }
  }

  /// DELETE request
  static Future<ApiResponse> delete(
    String path, {
    bool requireAuth = false,
  }) async {
    try {
      final uri = ApiConfig.uri(path);

      Future<http.Response> doRequest() async {
        final headers = await _getHeaders(includeAuth: requireAuth);
        return http.delete(uri, headers: headers).timeout(const Duration(seconds: 30));
      }

      if (requireAuth) {
        return _executeWithAuthRetry(doRequest);
      }
      return _handleResponse(await doRequest());
    } catch (e) {
      return ApiResponse.error('Error en solicitud DELETE: $e');
    }
  }

  /// Maneja la respuesta HTTP.
  ///
  /// IMPORTANTE: este método es síncrono y no puede intentar refresh.
  /// La renovación del token se hace en [_executeWithRetry], que envuelve
  /// cada petición autenticada.
  static ApiResponse _handleResponse(http.Response response) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse.success(data['data'] ?? data);
      } else if (response.statusCode == 401) {
        return ApiResponse.error(
          data['error']?['message'] ?? 'No autorizado',
          code: 'UNAUTHORIZED',
        );
      } else if (response.statusCode == 403) {
        return ApiResponse.error(
          data['error']?['message'] ?? 'Acceso denegado',
          code: 'FORBIDDEN',
        );
      } else if (response.statusCode == 404) {
        return ApiResponse.error(
          data['error']?['message'] ?? 'Recurso no encontrado',
          code: 'NOT_FOUND',
        );
      } else {
        return ApiResponse.error(
          data['error']?['message'] ?? 'Error en la solicitud',
          code: data['error']?['code'],
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      return ApiResponse.error('Error al procesar respuesta: $e');
    }
  }
}

/// Clase para envolver respuestas de API
class ApiResponse {
  final bool success;
  final dynamic data;
  final String? error;
  final String? code;
  final int? statusCode;

  ApiResponse({
    required this.success,
    this.data,
    this.error,
    this.code,
    this.statusCode,
  });

  factory ApiResponse.success(dynamic data) {
    return ApiResponse(
      success: true,
      data: data,
    );
  }

  factory ApiResponse.error(
    String error, {
    String? code,
    int? statusCode,
  }) {
    return ApiResponse(
      success: false,
      error: error,
      code: code,
      statusCode: statusCode,
    );
  }
}