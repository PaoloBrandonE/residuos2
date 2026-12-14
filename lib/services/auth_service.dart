import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/user_models.dart';
import '../utils/image_utils.dart';
import 'api_client.dart';

// ═══════════════════════════════════════════════════════════════════
// SERVICIO DE AUTENTICACIÓN - INTEGRACIÓN REAL
// ═══════════════════════════════════════════════════════════════════
class AuthService {
  static const String _keyRememberMe = 'remember_me';
  static const String _keySavedEmail = 'saved_email';
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserId = 'user_id';
  static const String _keyUserRol = 'user_rol';
  static const String _keyUserRolId = 'user_rol_id';
  static const String _keyUserNombre = 'user_nombre';
  static const String _keyUserPrimerApellido = 'user_primer_apellido';
  static const String _keyUserSegundoApellido = 'user_segundo_apellido';
  static const String _keyUserTelefono = 'user_telefono';
  static const String _keyUserDireccion = 'user_direccion';
  static const String _keyUserMunicipio = 'user_municipio';
  static const String _keyUserFotoUrl = 'user_foto_url';
  static const String _keyUserZona = 'user_id_zona';
  static const String _keyUserLatitud = 'user_latitud';
  static const String _keyUserLongitud = 'user_longitud';

  /// Registra un nuevo usuario en el backend
  /// ✅ Se agregó el parámetro nombreCompleto
  Future<(PerfilUsuarioModel?, String?)> registrar({
    required String nombre,
    required String primerApellido,
    required String segundoApellido,
    required String nombreCompleto,
    required String email,
    required String password,
    required String rol,
    String? direccion,
    double? latitud,
    double? longitud,
  }) async {
    try {
      final response = await ApiClient.post(
        '/api/auth/signup',
        body: {
          'nombre': nombre.trim(),
          'primer_apellido': primerApellido.trim(),
          'segundo_apellido': segundoApellido.trim(),
          'email': email.trim().toLowerCase(),
          'password': password.trim(),
          'rol': rol,
          if (latitud != null) 'latitud': latitud,
          if (longitud != null) 'longitud': longitud,
        },
      );

      if (response.success) {
        final data = response.data as Map<String, dynamic>;
        final token = data['accessToken'] as String?;
        final refreshToken = data['refreshToken'] as String?;

        if (token != null) {
          await ApiClient.setToken(token);
        }
        if (refreshToken != null) {
          await ApiClient.setRefreshToken(refreshToken);
        }

        // ✅ Si el backend no devuelve nombre_completo en la respuesta,
        // usamos el que el usuario acaba de escribir como respaldo.
        final userData = Map<String, dynamic>.from(
          (data['user'] ?? data) as Map<String, dynamic>,
        );
        userData['nombre_completo'] ??= nombreCompleto.trim();

        final user = _mapToUser(userData);
        await _guardarSesion(user: user, recordarme: false);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al registrar: $e');
    }
  }

  /// Login de usuario contra el backend
  Future<(PerfilUsuarioModel?, String?)> login({
    required String email,
    required String password,
    bool recordarme = false,
  }) async {
    try {
      final response = await ApiClient.post(
        '/api/auth/login',
        body: {
          'email': email.trim().toLowerCase(),
          'password': password.trim(),
        },
      );

      if (response.success) {
        final data = response.data as Map<String, dynamic>;
        final token = data['accessToken'] as String?;
        final refreshToken = data['refreshToken'] as String?;

        if (token != null) {
          await ApiClient.setToken(token);
        }
        if (refreshToken != null) {
          await ApiClient.setRefreshToken(refreshToken);
        }

        final user = _mapToUser(data['user'] ?? data);
        await _guardarSesion(user: user, recordarme: recordarme);
        return (user, null);
      } else {
        return (null, response.error ?? 'Error al iniciar sesión');
      }
    } catch (e) {
      return (null, 'Error de conexión: $e');
    }
  }

  /// Obtiene el perfil del usuario actual desde el backend
  Future<(PerfilUsuarioModel?, String?)> obtenerPerfil() async {
    try {
      final response = await ApiClient.get(
        '/api/auth/me',
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUser(response.data as Map<String, dynamic>);
        await _guardarSesion(user: user, recordarme: false);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al obtener perfil: $e');
    }
  }

  /// Actualiza el perfil del usuario en el backend
  Future<(PerfilUsuarioModel?, String?)> actualizarPerfil({
    required String nombre,
    String? primerApellido,
    String? segundoApellido,
    String? telefono,
    String? direccion,
  }) async {
    try {
      final Map<String, dynamic> body = {
        'nombre': nombre.trim(),
      };

      // Agregar campos opcionales solo si tienen valor
      if (primerApellido != null && primerApellido.isNotEmpty) {
        body['primer_apellido'] = primerApellido.trim();
      }
      if (segundoApellido != null && segundoApellido.isNotEmpty) {
        body['segundo_apellido'] = segundoApellido.trim();
      }
      if (telefono != null && telefono.isNotEmpty) {
        body['telefono'] = telefono.trim();
      }
      if (direccion != null && direccion.isNotEmpty) {
        body['direccion'] = direccion.trim();
      }

      // ✅ Recalculamos y enviamos también nombre_completo para que el
      // backend lo persista actualizado si el usuario cambió nombre/apellidos.
      final primerApellidoFinal = (primerApellido ?? '').trim();
      final segundoApellidoFinal = (segundoApellido ?? '').trim();
      String nombreCompletoNuevo = nombre.trim();
      if (primerApellidoFinal.isNotEmpty) {
        nombreCompletoNuevo += ' $primerApellidoFinal';
      }
      if (segundoApellidoFinal.isNotEmpty) {
        nombreCompletoNuevo += ' $segundoApellidoFinal';
      }
      body['nombre_completo'] = nombreCompletoNuevo;

      final response = await ApiClient.patch(
        '/api/auth/me',
        body: body,
        requireAuth: true,
      );

      if (response.success) {
        final userData = Map<String, dynamic>.from(
          response.data as Map<String, dynamic>,
        );
        // ✅ Respaldo por si el backend no devuelve nombre_completo actualizado
        userData['nombre_completo'] ??= nombreCompletoNuevo;

        final user = _mapToUser(userData);
        await _guardarSesion(user: user, recordarme: false);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al actualizar perfil: $e');
    }
  }

  /// Actualiza solo la ubicación (latitud/longitud) del usuario
  Future<String?> actualizarUbicacion({
    required double latitud,
    required double longitud,
  }) async {
    try {
      final response = await ApiClient.patch(
        '/api/auth/me',
        body: {
          'latitud': latitud,
          'longitud': longitud,
        },
        requireAuth: true,
      );

      if (response.success) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble(_keyUserLatitud, latitud);
        await prefs.setDouble(_keyUserLongitud, longitud);
        return null;
      } else {
        return response.error;
      }
    } catch (e) {
      return 'Error al actualizar ubicación: $e';
    }
  }

  /// Sube/actualiza la foto de perfil del usuario.
  ///
  /// [archivo] puede ser:
  /// - Un `XFile` (image_picker, compatible con web/móvil): se envían los bytes.
  /// - Un `http.MultipartFile` ya preparado.
  Future<(PerfilUsuarioModel?, String?)> actualizarFotoPerfil(dynamic archivo) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        ApiConfig.uri('/api/auth/me/avatar'),
      );

      final token = await ApiClient.getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      if (archivo is http.MultipartFile) {
        request.files.add(archivo);
      } else {
        final String nombre = archivo.name ?? 'avatar.jpg';
        final mimeType = ImageUtils.getImageMimeType(nombre);
        final bytes = await archivo.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'avatar',
            bytes,
            filename: nombre,
            contentType: MediaType.parse(mimeType),
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && decoded['success'] == true) {
        final data = decoded['data'] as Map<String, dynamic>?;
        final avatarUrl = data?['avatarUrl'] as String?;
        if (avatarUrl == null || avatarUrl.isEmpty) {
          return (null, 'El servidor no devolvió la URL del avatar.');
        }

        // La respuesta del upload confirma la URL; el GET posterior confirma
        // la persistencia en perfil_usuario y actualiza la sesión completa.
        final (perfil, perfilError) = await obtenerPerfil();
        if (perfil != null) return (perfil, null);

        // Si el GET falla transitoriamente, no se pierde el cambio recién
        // confirmado por el backend: se actualiza la sesión local con la URL.
        final sesion = await obtenerSesionActiva();
        if (sesion != null) {
          final actualizado = sesion.copyWith(fotoUrl: avatarUrl);
          await _guardarSesion(user: actualizado, recordarme: false);
          return (actualizado, null);
        }

        return (null, perfilError ?? 'No se pudo actualizar la sesión del usuario.');
      } else {
        final error = decoded['error'] as Map<String, dynamic>?;
        return (null, error?['message'] as String? ?? 'Error al subir avatar');
      }
    } catch (e) {
      return (null, 'Error al subir la foto de perfil: $e');
    }
  }

  /// Cambia la contraseña del usuario
  Future<String?> cambiarPassword({
    required String passwordActual,
    required String passwordNueva,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString(_keyUserId);

      if (userId == null || userId.isEmpty) {
        return 'Usuario no autenticado';
      }

      final response = await ApiClient.patch(
        '/api/auth/me/password',
        body: {
          'password_actual': passwordActual,
          'password_nueva': passwordNueva,
        },
        requireAuth: true,
      );

      if (response.success) {
        return null;
      } else {
        return response.error;
      }
    } catch (e) {
      return 'Error al cambiar contraseña: $e';
    }
  }

  /// Elimina permanentemente la cuenta del usuario autenticado
  Future<String?> eliminarCuenta() async {
    try {
      final response = await ApiClient.delete(
        '/api/auth/me',
        requireAuth: true,
      );
      return response.success ? null : (response.error ?? 'Error al eliminar cuenta');
    } catch (e) {
      return 'Error al eliminar cuenta: $e';
    }
  }

  /// Exporta los datos personales del usuario
  Future<(Map<String, dynamic>?, String?)> exportarDatos() async {
    try {
      final response = await ApiClient.get(
        '/api/auth/me/export',
        requireAuth: true,
      );
      if (response.success) {
        return (response.data as Map<String, dynamic>?, null);
      } else {
        return (null, response.error ?? 'Error al exportar datos');
      }
    } catch (e) {
      return (null, 'Error al exportar datos: $e');
    }
  }

  /// Intenta renovar el access token usando el refresh token.
  /// Retorna `true` si la renovación fue exitosa.
  Future<bool> refreshAccessToken() async {
    return ApiClient.tryRefreshToken();
  }

  /// Valida que la sesión actual sea válida contra el backend.
  ///
  /// Primero intenta obtener el perfil (`GET /api/auth/me`). Si el access
  /// token expiró (401), intenta renovarlo con el refresh token y reintenta.
  /// Si todo falla, limpia la sesión local y retorna `null`.
  Future<PerfilUsuarioModel?> validarSesion() async {
    // Paso 1: intentar obtener el perfil con el token actual
    try {
      final response = await ApiClient.get(
        '/api/auth/me',
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUser(response.data as Map<String, dynamic>);
        await _guardarSesion(user: user, recordarme: false);
        return user;
      }

      // Si es 401, el token expiró — _executeWithAuthRetry ya intentó refresh
      // Si llegamos aquí, el refresh también falló o no hay refresh token
      if (response.code == 'UNAUTHORIZED') {
        await _limpiarSesionCompleta();
        return null;
      }

      // Otro error (ej. red): no limpiar sesión, devolver la local
      final sesionLocal = await obtenerSesionActiva();
      return sesionLocal;
    } catch (e) {
      // Error de red: no limpiar sesión, devolver la local
      final sesionLocal = await obtenerSesionActiva();
      return sesionLocal;
    }
  }

  /// Cierra la sesión
  Future<void> logout() async {
    try {
      await ApiClient.post(
        '/api/auth/logout',
        body: {},
        requireAuth: true,
      );
    } catch (e) {
      // Ignorar errores de logout en backend
    }

    await _limpiarSesionCompleta();
  }

  /// Limpia completamente los datos de sesión local (sin llamar al backend).
  Future<void> _limpiarSesionCompleta() async {
    await ApiClient.clearToken();
    await ApiClient.clearRefreshToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserRol);
    await prefs.remove(_keyUserRolId);
    await prefs.remove(_keyUserNombre);
    await prefs.remove(_keyUserPrimerApellido);
    await prefs.remove(_keyUserSegundoApellido);
    await prefs.remove(_keyUserTelefono);
    await prefs.remove(_keyUserDireccion);
    await prefs.remove(_keyUserMunicipio);
    await prefs.remove(_keyUserFotoUrl);
    await prefs.remove(_keyUserZona);
    await prefs.remove(_keyUserLatitud);
    await prefs.remove(_keyUserLongitud);
    await prefs.remove(_keyRememberMe);
    await prefs.remove(_keySavedEmail);
  }

  /// Guarda la sesión del usuario localmente
  Future<void> _guardarSesion({
    required PerfilUsuarioModel user,
    required bool recordarme,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setBool(_keyRememberMe, recordarme);
    await prefs.setString(_keyUserEmail, user.email);

    // Guardar ID solo si no está vacío
    if (user.id.isNotEmpty) {
      await prefs.setString(_keyUserId, user.id);
    }

    await prefs.setString(_keyUserRol, user.rol);
    if (user.rolId != null) {
      await prefs.setInt(_keyUserRolId, user.rolId!);
    }
    await prefs.setString(_keyUserNombre, user.nombre);
    await prefs.setString(_keyUserPrimerApellido, user.primerApellido ?? '');
    await prefs.setString(_keyUserSegundoApellido, user.segundoApellido ?? '');
    await prefs.setString(_keyUserTelefono, user.telefono ?? '');
    await prefs.setString(_keyUserDireccion, user.direccion ?? '');
    await prefs.setString(_keyUserMunicipio, user.municipio ?? '');
    await prefs.setString(_keyUserFotoUrl, user.fotoUrl ?? '');

    if (user.telefono != null) {
      await prefs.setString(_keyUserTelefono, user.telefono!);
    }
    if (user.direccion != null) {
      await prefs.setString(_keyUserDireccion, user.direccion!);
    }
    if (user.municipio != null) {
      await prefs.setString(_keyUserMunicipio, user.municipio!);
    }
    if (user.fotoUrl != null) {
      await prefs.setString(_keyUserFotoUrl, user.fotoUrl!);
    }
    if (user.latitud != null) {
      await prefs.setDouble(_keyUserLatitud, user.latitud!);
    }
    if (user.longitud != null) {
      await prefs.setDouble(_keyUserLongitud, user.longitud!);
    }

    if (recordarme) {
      await prefs.setString(_keySavedEmail, user.email);
    } else {
      await prefs.remove(_keySavedEmail);
    }
  }

  /// Obtiene el email guardado para "recordarme"
  Future<String?> cargarEmailGuardado() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyRememberMe) ?? false) {
      return prefs.getString(_keySavedEmail);
    }
    return null;
  }

  /// Obtiene el estado de "recordarme"
  Future<bool> obtenerRecordarme() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRememberMe) ?? false;
  }

  /// Obtiene la sesión activa del usuario (desde SharedPreferences)
  Future<PerfilUsuarioModel?> obtenerSesionActiva() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    if (!loggedIn) return null;

    final id = prefs.getString(_keyUserId) ?? '';
    final email = prefs.getString(_keyUserEmail) ?? '';
    final rol = prefs.getString(_keyUserRol) ?? '';
    final rolId = prefs.getInt(_keyUserRolId);
    final nombre = prefs.getString(_keyUserNombre) ?? '';
    final primerApellido = prefs.getString(_keyUserPrimerApellido) ?? '';
    final segundoApellido = prefs.getString(_keyUserSegundoApellido) ?? '';
    final telefono = prefs.getString(_keyUserTelefono) ?? '';
    final direccion = prefs.getString(_keyUserDireccion) ?? '';
    final municipio = prefs.getString(_keyUserMunicipio) ?? '';
    final fotoUrl = prefs.getString(_keyUserFotoUrl) ?? '';
    final idZona = prefs.getInt(_keyUserZona);
    final latitud = prefs.getDouble(_keyUserLatitud);
    final longitud = prefs.getDouble(_keyUserLongitud);

    if (email.isEmpty) return null;

    return PerfilUsuarioModel(
      id: id,
      nombre: nombre,
      email: email,
      rol: rol,
      rolId: rolId,
      primerApellido: primerApellido,
      segundoApellido: segundoApellido,
      telefono: telefono,
      direccion: direccion,
      municipio: municipio,
      fotoUrl: fotoUrl.isEmpty ? null : fotoUrl,
      latitud: latitud,
      longitud: longitud,
    );
  }

  /// Verifica si el usuario actual es admin
  Future<bool> esUsuarioAdmin() async {
    final user = await obtenerSesionActiva();
    return user?.esAdmin ?? false;
  }

  /// Mapea datos de API al modelo PerfilUsuarioModel.
  /// Delega en fromJson para que exista una única fuente de verdad
  /// para el mapeo de campos JSON → modelo.
  PerfilUsuarioModel _mapToUser(Map<String, dynamic> data) {
    return PerfilUsuarioModel.fromJson(data);
  }
}
