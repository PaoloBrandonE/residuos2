import { apiGet, apiPatch } from './apiClient';

export interface NotificacionModel {
  id: number;
  titulo: string;
  mensaje: string;
  tipo: string;
  canal: string | null;
  estado: string | null;
  leida: boolean;
  createdAt: string;
}

function fromJson(json: Record<string, any>): NotificacionModel {
  return {
    id: (json['id_notificacion'] ?? 0) as number,
    titulo: (json['titulo'] ?? '').toString(),
    mensaje: (json['mensaje'] ?? '').toString(),
    tipo: (json['tipo'] ?? '').toString(),
    canal: json['canal'] ? String(json['canal']) : null,
    estado: json['estado'] ? String(json['estado']) : null,
    leida: (json['leida'] ?? false) as boolean,
    createdAt: json['created_at'] ?? json['createdAt'] ?? new Date().toISOString(),
  };
}

class NotificacionesService {
  /** GET /api/notificaciones?limit=&offset= */
  async listarNotificaciones(params?: {
    limit?: number;
    offset?: number;
  }): Promise<{ notificaciones: NotificacionModel[] | null; total: number; error: string | null }> {
    try {
      const limit = params?.limit ?? 50;
      const offset = params?.offset ?? 0;
      const response = await apiGet<{ notificaciones?: Array<Record<string, any>>; total?: number }>(
        `/api/notificaciones?limit=${limit}&offset=${offset}`,
        { requireAuth: true }
      );
      if (response.success && response.data) {
        const lista = (response.data.notificaciones ?? []).map((n) => fromJson(n));
        return { notificaciones: lista, total: response.data.total ?? lista.length, error: null };
      }
      return { notificaciones: null, total: 0, error: response.error };
    } catch (e) {
      return { notificaciones: null, total: 0, error: `Error al cargar notificaciones: ${e}` };
    }
  }

  /** PATCH /api/notificaciones/:id/leida */
  async marcarLeida(id: number): Promise<string | null> {
    try {
      const response = await apiPatch(`/api/notificaciones/${id}/leida`, {}, { requireAuth: true });
      return response.success ? null : response.error ?? 'Error al marcar como leída';
    } catch (e) {
      return `Error al marcar como leída: ${e}`;
    }
  }

  /** PATCH /api/notificaciones/leidas */
  async marcarTodasLeidas(): Promise<string | null> {
    try {
      const response = await apiPatch('/api/notificaciones/leidas', {}, { requireAuth: true });
      return response.success ? null : response.error ?? 'Error al marcar como leídas';
    } catch (e) {
      return `Error al marcar como leídas: ${e}`;
    }
  }
}

export const notificacionesService = new NotificacionesService();