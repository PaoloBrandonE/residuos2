import { apiGet, apiPatch } from './apiClient';
import {
  buildNombreIndex,
  rootRolesFromJson,
  rootUserFromJson,
  type RootRolModel,
  type RootUserModel,
} from '../models/userModels';

/**
 * Servicio del Gestor Global de Usuarios (Rol Root).
 *
 * Reutiliza únicamente endpoints existentes del backend:
 *   - GET  /api/users                  → lista usuarios (tabla users) — más completo
 *   - GET  /api/usuarios               → perfiles (nombre/apellido por email)
 *   - GET  /api/roles                  → roles dinámicos (tabla roles)
 *   - PATCH /api/users/:id             → cambiar rol (body: { rol })
 *   - PATCH /api/users/:id/status      → activar/desactivar (body: { activo })
 *
 * Todos requieren autenticación (JWT Root) excepto /api/roles (público).
 */
class UserService {
  /** Lista todos los usuarios de tabla users + enriquece nombre completo */
  async listarUsuarios(): Promise<{ data: RootUserModel[]; error: string | null }> {
    try {
      // 1) Usuarios de tabla users (fuente principal)
      const usersRes = await apiGet<Record<string, any>>('/api/users', { requireAuth: true });
      if (!usersRes.success || !usersRes.data) {
        return { data: [], error: usersRes.error };
      }

      const usersRaw = (usersRes.data['users'] ?? usersRes.data['data'] ?? usersRes.data) as
        | Array<Record<string, any>>
        | Record<string, any>;
      const usersArray = Array.isArray(usersRaw)
        ? usersRaw
        : Array.isArray(usersRaw['users'])
          ? usersRaw['users']
          : Object.values(usersRaw).filter((v) => typeof v === 'object' && v !== null);

      const usuarios = usersArray.map(rootUserFromJson);

      // 2) Perfiles (nombre completo, avatar) — fallback tolerante
      let indiceNombre: Record<string, string> = {};
      try {
        const perfilesRes = await apiGet<Record<string, any>>('/api/usuarios', {
          requireAuth: true,
        });
        if (perfilesRes.success && perfilesRes.data) {
          const perfilesRaw = (perfilesRes.data['usuarios'] ?? perfilesRes.data['data'] ?? []) as Array<Record<string, any>>;
          indiceNombre = buildNombreIndex(perfilesRaw);
        }
      } catch {
        // El listado principal sigue funcionando sin nombre completo
      }

      // 3) Fusionar
      const fusionados = usuarios.map((u) => ({
        ...u,
        nombreCompleto: indiceNombre[u.email.toLowerCase()] ?? '',
      }));

      return { data: fusionados, error: null };
    } catch (e) {
      return { data: [], error: `Error al listar usuarios: ${e}` };
    }
  }

  /** Obtiene los roles desde /api/roles (público, sin hardcode) */
  async listarRoles(): Promise<{ data: RootRolModel[]; error: string | null }> {
    try {
      const res = await apiGet<Record<string, any>>('/api/roles');
      if (res.success && res.data) {
        return { data: rootRolesFromJson(res.data), error: null };
      }
      return { data: [], error: res.error };
    } catch (e) {
      return { data: [], error: `Error al obtener roles: ${e}` };
    }
  }

  /** Cambia el rol de un usuario — PATCH /api/users/:id */
  async cambiarRol(
    id: string,
    rol: string
  ): Promise<{ data: RootUserModel | null; error: string | null }> {
    try {
      const res = await apiPatch<Record<string, any>>(`/api/users/${id}`, { rol }, { requireAuth: true });
      if (res.success && res.data) {
        return { data: rootUserFromJson(res.data), error: null };
      }
      return { data: null, error: res.error ?? 'No se pudo actualizar el rol.' };
    } catch (e) {
      return { data: null, error: `Error al cambiar rol: ${e}` };
    }
  }

  /** Activa/desactiva un usuario — PATCH /api/users/:id/status */
  async cambiarEstado(
    id: string,
    activo: boolean
  ): Promise<{ data: RootUserModel | null; error: string | null }> {
    try {
      const res = await apiPatch<Record<string, any>>(
        `/api/users/${id}/status`,
        { activo },
        { requireAuth: true }
      );
      if (res.success && res.data) {
        return { data: rootUserFromJson(res.data), error: null };
      }
      return { data: null, error: res.error ?? 'No se pudo actualizar el estado.' };
    } catch (e) {
      return { data: null, error: `Error al actualizar estado: ${e}` };
    }
  }
}

export const userService = new UserService();