import '../models/user_models.dart';
import 'api_client.dart';

/// Servicio del Gestor Global de Usuarios (Rol Root).
///
/// Reutiliza únicamente endpoints existentes del backend:
///   - GET    /api/users              → lista usuarios (tabla users) — más completo
///   - GET    /api/usuarios           → perfiles (nombre completo por email)
///   - GET    /api/roles              → roles dinámicos (tabla roles, público)
///   - PATCH  /api/users/:id          → cambiar rol (body: { rol })
///   - PATCH  /api/users/:id/status   → activar/desactivar (body: { activo })
class GestorUsuariosService {
  /// Lista todos los usuarios de tabla users + enriquece nombre completo.
  Future<({List<GestorUsuarioModel> usuarios, List<String> roles, String? error})>
      listar() async {
    try {
      // 1) Roles dinámicos (público) — no bloquea el listado
      final rolesRes = await ApiClient.get('/api/roles');
      final roles = <String>[];
      if (rolesRes.success && rolesRes.data is Map) {
        final rolesRaw = (rolesRes.data as Map)['roles'] as List? ?? [];
        for (final r in rolesRaw) {
          if (r is Map && r['nombre'] != null) {
            roles.add(r['nombre'].toString());
          }
        }
      }

      // 2) Usuarios de tabla users (fuente principal)
      final usersRes = await ApiClient.get('/api/users', requireAuth: true);
      if (!usersRes.success) {
        return (usuarios: <GestorUsuarioModel>[], roles: roles, error: usersRes.error);
      }

      final data = usersRes.data;
      List<Map<String, dynamic>> usersRaw = [];
      if (data is Map) {
        final users = data['users'] as List? ?? [];
        usersRaw = users.map((e) => e as Map<String, dynamic>).toList();
      } else if (data is List) {
        usersRaw = data.map((e) => e as Map<String, dynamic>).toList();
      }

      final usuarios = <GestorUsuarioModel>[
        for (final u in usersRaw) GestorUsuarioModel.fromUsersApi(u),
      ];

      // 3) Enriquecer con nombre completo desde /api/usuarios (fallback tolerante)
      try {
        final perfilesRes = await ApiClient.get('/api/usuarios', requireAuth: true);
        if (perfilesRes.success && perfilesRes.data is Map) {
          final perfilesRaw =
              ((perfilesRes.data as Map)['usuarios'] as List? ?? [])
                  .map((e) => e as Map<String, dynamic>)
                  .toList();
          final indice = <String, String>{};
          for (final p in perfilesRaw) {
            final correo = (p['correo'] ?? p['email'] ?? '').toString().toLowerCase();
            if (correo.isEmpty) continue;
            final nombre = (p['nombre'] ?? '').toString();
            final apellido = (p['apellido'] ?? '').toString();
            indice[correo] = '$nombre $apellido'.trim();
          }
          for (var i = 0; i < usuarios.length; i++) {
            final nombre = indice[usuarios[i].email.toLowerCase()];
            if (nombre != null && nombre.isNotEmpty) {
              usuarios[i] = GestorUsuarioModel(
                id: usuarios[i].id,
                nombreCompleto: nombre,
                email: usuarios[i].email,
                rol: usuarios[i].rol,
                rolId: usuarios[i].rolId,
                activo: usuarios[i].activo,
                avatarUrl: usuarios[i].avatarUrl,
                fechaRegistro: usuarios[i].fechaRegistro,
                ultimoLogin: usuarios[i].ultimoLogin,
              );
            }
          }
        }
      } catch (_) {
        // El listado principal sigue funcionando sin nombre completo
      }

      return (usuarios: usuarios, roles: roles, error: null);
    } catch (e) {
      return (
        usuarios: <GestorUsuarioModel>[],
        roles: <String>[],
        error: 'Error al listar usuarios: $e',
      );
    }
  }

  /// Cambia el rol de un usuario — PATCH /api/users/:id
  Future<({bool ok, String? error})> cambiarRol(String id, String rol) async {
    try {
      final res = await ApiClient.patch(
        '/api/users/$id',
        body: {'rol': rol},
        requireAuth: true,
      );
      if (res.success) return (ok: true, error: null);
      return (ok: false, error: res.error);
    } catch (e) {
      return (ok: false, error: 'Error al cambiar rol: $e');
    }
  }

  /// Activa/desactiva un usuario — PATCH /api/users/:id/status
  Future<({bool ok, String? error})> cambiarEstado(String id, bool activo) async {
    try {
      final res = await ApiClient.patch(
        '/api/users/$id/status',
        body: {'activo': activo},
        requireAuth: true,
      );
      if (res.success) return (ok: true, error: null);
      return (ok: false, error: res.error);
    } catch (e) {
      return (ok: false, error: 'Error al actualizar estado: $e');
    }
  }
}