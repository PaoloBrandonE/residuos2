import { apiGet, apiPost, apiPatch } from './apiClient';
import type { MunicipalidadModel, MunicipalidadCrearModel, MunicipalidadEditarModel } from '../models/municipalidadModels';

const ERR = 'Backend de municipalidades no implementado aun.';

class MunicipalidadService {
  async listar(): Promise<{ data: MunicipalidadModel[] | null; error: string | null }> {
    try {
      const r = await apiGet<Record<string, any>>('/api/municipalidades', { requireAuth: true });
      if (r.success && r.data) {
        const list = Array.isArray(r.data['municipalidades']) ? r.data['municipalidades'] as any[] : [];
        return { data: list as unknown as MunicipalidadModel[], error: null };
      }
    } catch {}
    return { data: null, error: ERR };
  }

  async crear(body: MunicipalidadCrearModel): Promise<{ data: MunicipalidadModel | null; error: string | null }> {
    try {
      const r = await apiPost<Record<string, any>>('/api/municipalidades', { ...body }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as MunicipalidadModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }

  async editar(id: string, body: MunicipalidadEditarModel): Promise<{ data: MunicipalidadModel | null; error: string | null }> {
    try {
      const r = await apiPatch<Record<string, any>>(`/api/municipalidades/${id}`, { ...body }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as MunicipalidadModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }

  async cambiarEstado(id: string, activo: boolean): Promise<{ data: MunicipalidadModel | null; error: string | null }> {
    try {
      const r = await apiPatch<Record<string, any>>(`/api/municipalidades/${id}/status`, { activo }, { requireAuth: true });
      if (r.success && r.data) return { data: r.data as unknown as MunicipalidadModel, error: null };
    } catch {}
    return { data: null, error: ERR };
  }
}

export const municipalidadService = new MunicipalidadService();