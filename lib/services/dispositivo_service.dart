import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'api_client.dart';

/// Servicio para registrar/actualizar el FCM Token del dispositivo en el backend.
///
/// Consume: POST /api/dispositivos/token (protegido con JWT).
/// - El user_id se obtiene automáticamente del token JWT en el servidor.
/// - Los errores NUNCA cierran sesión ni se muestran al usuario; solo se
///   imprimen en consola.
class DispositivoService {
  /// Obtiene el FCM token actual de FirebaseMessaging.
  Future<String?> _obtenerFcmToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      // Solo log: no interrumpir el flujo de login.
      // ignore: avoid_print
      print('[FCM] Error al obtener token: $e');
      return null;
    }
  }

  /// Obtiene la plataforma actual (android/ios/web).
  String _obtenerPlataforma() {
    if (kIsWeb) return 'web';
    // En web, no usamos Platform; si no es web, la app es móvil o desktop
    return 'android';
  }

  /// Obtiene el "modelo" del dispositivo (información del SO).
  String _obtenerModelo() {
    if (kIsWeb) return 'navegador';
    return 'desconocido';
  }

  /// Registra el FCM token del dispositivo en el backend.
  ///
  /// [versionApp] Versión de la app (p.ej. "1.0.0").
  /// Si ocurre un error, solo se imprime en consola:
  /// - NO cierra sesión.
  /// - NO muestra error al usuario.
  Future<void> registrarToken({String versionApp = '1.0.0'}) async {
    final token = await _obtenerFcmToken();
    if (token == null || token.isEmpty) {
      // ignore: avoid_print
      print('[FCM] ⚠️ Token nulo o vacío — no se registrará dispositivo.');
      return;
    }

    // ignore: avoid_print
    print('[FCM] 📤 Enviando token al backend: [reservado]...');

    try {
      final response = await ApiClient.post(
        '/api/dispositivos/token',
        body: {
          'fcm_token': token,
          'plataforma': _obtenerPlataforma(),
          'modelo': _obtenerModelo(),
          'version_app': versionApp,
        },
        requireAuth: true,
      );

      if (response.success) {
        // ignore: avoid_print
        print('[FCM] ✅ Token registrado exitosamente en backend.');
      } else {
        // ignore: avoid_print
        print('[FCM] ❌ Error al registrar token: ${response.error} (code: ${response.code}, status: ${response.statusCode})');
      }
    } catch (e) {
      // ignore: avoid_print
      print('[FCM] ❌ Excepción al registrar token: $e');
    }
  }

  /// Se suscribe a `FirebaseMessaging.onTokenRefresh` para re-registrar
  /// automáticamente el token cuando Firebase lo renueve.
  ///
  /// [versionApp] Versión de la app (p.ej. "1.0.0").
  void escucharRenovacionToken({String versionApp = '1.0.0'}) {
    final messaging = FirebaseMessaging.instance;
    messaging.onTokenRefresh.listen((nuevoToken) {
      // ignore: avoid_print
      print('[FCM] Token renovado, registrando en backend...');
      registrarToken(versionApp: versionApp);
    });
  }
}