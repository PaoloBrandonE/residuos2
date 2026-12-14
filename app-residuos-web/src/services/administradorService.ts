import { apiGet, apiPost, apiPatch } from './apiClient';
import type { AdministradorModel, AdministradorCrearModel, AdministradorEditarModel } from '../models/administradorModels';

const ERR = 'Backend de administradores no implementado aun.';

class AdministradorService {
  async listar(): Promise<{ data: AdministradorModel[] | null; error: string | null }> {
    try {
      const r = await apiGet<Record<string, any>>('/api/administradores', { requireAuth: true });
      if (r.success && r.data) {
        const list = Array.isArray(r.data['administradores']) ? r.data['administradores'] as any[] : [];
        return { data: list as unknown as AdministradorModel[], error: null };
      }
    } catch {}
    return { data: null, error: ERR };
  }

  async crear(body: AdministradorCrearModel): Promise<{ data: AdministradorModel | null; error: string | null }> {
    try {
      const r = await apiPost<Record<string, any>>('/api/administradores', { ...body }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as AdministradorModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }

  async editar(id: string, body: AdministradorEditarModel): Promise<{ data: AdministradorModel | null; error: string | null }> {
    try {
      const r = await apiPatch<Record<string, any>>(`/api/administradores/${id}`, { ...body }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as AdministradorModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }

  async eliminar(id: string): Promise<{ error: string | null }> {
    try {
      const r = await apiPatch<Record<string, any>>(`/api/administradores/${id}/eliminar`, {}, { requireAuth: true });
      if (r.success) return { error: null };
    } catch {}
    return { error: ERR };
  }

  async cambiarEstado(id: string, activo: boolean): Promise<{ data: AdministradorModel | null; error: string | null }> {
    try {
      const r = await apiPatch<Record<string, any>>(`/api/administradores/${id}/status`, { activo }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as AdministradorModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }
}

export const administradorService = new AdministradorService();