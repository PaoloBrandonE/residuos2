import { apiGet, apiPatch } from './apiClient';

/** Usuario auth - espejo de formatUser (backend) */
export interface UsuarioAdminModel {
  id: string;
  email: string;
  nombre: string;
  rol: string;
  rolId: number | null;
  activo: boolean;
  avatarUrl: string | null;
  idZona: number | null;
  createdAt: string | null;
  ultimoLogin: string | null;
}

export const ROLES_VALIDOS = ['Root', 'Administrador Municipalidad', 'Recolector', 'Ciudadano'];

function fromUser(json: Record<string, any>): UsuarioAdminModel {
  return {
    id: json['id']?.toString() ?? '',
    email: json['email'] ?? '',
    nombre: json['nombre'] ?? json['name'] ?? '',
    rol: json['rol'] ?? 'Ciudadano',
    rolId: (json['rolId'] ?? json['rol_id'] ?? null) as number | null,
    activo: json['activo'] ?? true,
    avatarUrl: json['avatarUrl'] ?? json['avatar_url'] ?? null,
    idZona: (json['idZona'] ?? json['id_zona'] ?? null) as number | null,
    createdAt: json['createdAt'] ?? json['created_at'] ?? null,
    ultimoLogin: json['ultimoLogin'] ?? json['ultimo_login'] ?? null,
  };
}

class UsuariosService {
  async listarUsers(): Promise<{ usuarios: UsuarioAdminModel[]; error: string | null }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/users', { requireAuth: true });
      if (response.success && response.data) {
        const list = Array.isArray(response.data['users'])
          ? (response.data['users'] as Array<Record<string, any>>)
          : [];
        return { usuarios: list.map(fromUser), error: null };
      }
      return { usuarios: [], error: response.error };
    } catch (e) {
      return { usuarios: [], error: 'Error al listar usuarios' };
    }
  }

  async cambiarRol(id: string, rol: string): Promise<{ usuario: UsuarioAdminModel | null; error: string | null }> {
    try {
      const response = await apiPatch<Record<string, any>>(`/api/users/${id}`, { rol }, { requireAuth: true });
      if (response.success && response.data) return { usuario: fromUser(response.data), error: null };
      return { usuario: null, error: response.error };
    } catch (e) {
      return { usuario: null, error: 'Error al cambiar rol' };
    }
  }

  async cambiarEstado(id: string, activo: boolean): Promise<{ usuario: UsuarioAdminModel | null; error: string | null }> {
    try {
      const response = await apiPatch<Record<string, any>>(`/api/users/${id}/status`, { activo }, { requireAuth: true });
      if (response.success && response.data) return { usuario: fromUser(response.data), error: null };
      return { usuario: null, error: response.error };
    } catch (e) {
      return { usuario: null, error: 'Error al actualizar estado' };
    }
  }
}

export const usuariosService = new UsuariosService();