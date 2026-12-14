import '../models/user_models.dart';
import '../models/zona_model.dart'; // ← faltaba este import
import 'api_client.dart';

/// Servicio para gestión de usuarios (requiere permisos admin)
class UserManagementService {
  /// Obtiene la lista de todos los usuarios desde /api/usuarios
  Future<(List<UsuarioModel>?, String?)> listarUsuarios() async {
    try {
      final response = await ApiClient.get(
        '/api/usuarios',
        requireAuth: true,
      );

      if (response.success) {
        final data = response.data;
        List<UsuarioModel> usuarios = [];

        if (data is Map) {
          final usuariosList = data['usuarios'] as List? ?? [];
          usuarios = usuariosList
              .map((u) => _mapToUsuario(u as Map<String, dynamic>))
              .toList();
        } else if (data is List) {
          usuarios = data
              .map((u) => _mapToUsuario(u as Map<String, dynamic>))
              .toList();
        }

        return (usuarios, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al listar usuarios: $e');
    }
  }

  /// Obtiene los detalles de un usuario específico
  Future<(UsuarioModel?, String?)> obtenerUsuario(String id) async {
    try {
      final response = await ApiClient.get(
        '/api/usuarios/$id',
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUsuario(response.data as Map<String, dynamic>);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al obtener usuario: $e');
    }
  }

  /// Actualiza los datos de un usuario
  Future<(UsuarioModel?, String?)> actualizarUsuario(
      String id,
      Map<String, dynamic> datos,
      ) async {
    try {
      final response = await ApiClient.patch(
        '/api/usuarios/$id',
        body: datos,
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUsuario(response.data as Map<String, dynamic>);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al actualizar usuario: $e');
    }
  }

  /// Desactiva un usuario
  Future<(UsuarioModel?, String?)> desactivarUsuario(String id) async {
    try {
      final response = await ApiClient.patch(
        '/api/usuarios/$id/disable',
        body: {},
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUsuario(response.data as Map<String, dynamic>);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al desactivar usuario: $e');
    }
  }

  /// Activa un usuario
  Future<(UsuarioModel?, String?)> activarUsuario(String id) async {
    try {
      final response = await ApiClient.patch(
        '/api/usuarios/$id/enable',
        body: {},
        requireAuth: true,
      );

      if (response.success) {
        final user = _mapToUsuario(response.data as Map<String, dynamic>);
        return (user, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al activar usuario: $e');
    }
  }

  /// Mapea datos de API (formato formatLegacyUsuario) a UsuarioModel
  UsuarioModel _mapToUsuario(Map<String, dynamic> data) {
    // Obtener apellido desde el campo concatenado 'apellido' o desde
    // los campos separados
    String apellido = data['apellido'] ?? '';
    if (apellido.isEmpty) {
      final p1 = (data['primer_apellido'] ?? '') as String;
      final p2 = (data['segundo_apellido'] ?? '') as String;
      apellido = '$p1 $p2'.trim();
    }

    // Obtener correo — puede venir en 'correo' o 'email'
    final correo = data['correo'] ?? data['email'] ?? '';

    // Obtener rol — puede venir como objeto anidado o string directo
    RolModel rolModel;
    final rolData = data['rol'];
    if (rolData is Map) {
      rolModel = RolModel.fromJson(rolData as Map<String, dynamic>);
    } else if (rolData is String) {
      // Fallback si solo tenemos el nombre del rol como string
      rolModel = RolModel(idRol: 1, nombre: rolData);
    } else {
      rolModel = RolModel(idRol: 1, nombre: 'Usuario');
    }

    // Obtener zona — puede venir como objeto anidado o solo id
    ZonaModel zonaModel;
    final zonaData = data['zona'];
    if (zonaData is Map) {
      zonaModel = ZonaModel.fromJson(zonaData as Map<String, dynamic>);
    } else {
      zonaModel = ZonaModel(idZona: 1, nombre: data['municipio'] ?? 'No asignada');
    }

    // Obtener fecha de registro
    DateTime fechaRegistro;
    final fechaStr = data['fecha_registro'] ?? data['fechaRegistro'];
    if (fechaStr != null && fechaStr is String) {
      fechaRegistro = DateTime.tryParse(fechaStr) ?? DateTime.now();
    } else {
      fechaRegistro = DateTime.now();
    }

    // Obtener estado
    bool activo = true;
    if (data['estado'] != null) {
      activo = data['estado'] is bool ? data['estado'] : data['estado'] == true;
    } else {
      activo = true;
    }

    return UsuarioModel(
      idUsuario: (data['idUsuario'] ?? data['id_usuario'] ?? 0) as int,
      nombre: data['nombre'] ?? '',
      apellido: apellido,
      correo: correo,
      telefono: data['telefono'] ?? '',
      estado: activo,
      rol: rolModel,
      zona: zonaModel,
      fechaRegistro: fechaRegistro,
    );
  }
}