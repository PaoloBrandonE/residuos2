import { apiGet, postMultipart } from './apiClient';

/**
 * Modelo mínimo de Reporte — espejo de ReporteModel (Flutter).
 * Solo incluye los campos que el Dashboard del Ciudadano necesita.
 */
export interface ReporteModel {
  id: number;
  titulo: string;
  descripcion: string;
  latitud: number;
  longitud: number;
  fotoUrl?: string | null;
  estado: string;
  estadoId?: number | null;
  zona?: string | null;
  zonaId?: number | null;
  createdAt: string;
}

/** Mapea la respuesta del backend al modelo ReporteModel */
function fromJson(json: Record<string, any>): ReporteModel {
  return {
    id: (json['idReporte'] ?? json['id'] ?? 0) as number,
    titulo: json['titulo'] ?? '',
    descripcion: json['descripcion'] ?? '',
    latitud: (json['latitud'] as number | null) ?? 0,
    longitud: (json['longitud'] as number | null) ?? 0,
    fotoUrl: json['fotoUrl'] ?? json['foto_url'] ?? null,
    estado: json['estado'] ?? 'Pendiente',
    estadoId: json['estadoId'] ?? json['estado_id'] ?? null,
    zona: json['zona'] ?? null,
    zonaId: json['zonaId'] ?? json['zona_id'] ?? null,
    createdAt: json['createdAt'] ?? json['created_at'] ?? new Date().toISOString(),
  };
}

/**
 * Servicio de reportes — espejo de ReporteService.listarMisReportes() (Flutter).
 * Endpoint: GET /api/mis-reportes (autenticado).
 */
class ReporteService {
  /**
   * Obtiene los distritos disponibles para el reporte.
   * Consume GET /api/reportes/distritos (público).
   * Si la API falla, usa el fallback MVP de 6 zonas (como Flutter).
   */
  async obtenerDistritos(): Promise<{ distritos: Array<{ idZona: number; nombre: string }>; error: string | null }> {
    const FALLBACK = [
      { idZona: 1, nombre: 'Cusco' },
      { idZona: 2, nombre: 'Santiago' },
      { idZona: 3, nombre: 'Wanchaq' },
      { idZona: 4, nombre: 'San Sebastián' },
      { idZona: 5, nombre: 'San Jerónimo' },
      { idZona: 6, nombre: 'Saylla' },
    ];
    try {
      const response = await apiGet<{ distritos?: string[] }>('/api/reportes/distritos');
      if (response.success && response.data?.distritos?.length) {
        // Mapear los nombres a idZona (índice + 1 = id de zona oficial)
        const distritos = response.data.distritos.map((nombre, i) => ({
          idZona: i + 1,
          nombre,
        }));
        return { distritos, error: null };
      }
      return { distritos: FALLBACK, error: null };
    } catch {
      return { distritos: FALLBACK, error: null };
    }
  }

  /**
   * Crea un nuevo reporte ciudadano.
   * Consume POST /api/reportes (multipart/form-data, campo de archivo: "foto").
   */
  async crearReporte(params: {
    titulo: string;
    descripcion: string;
    latitud: number;
    longitud: number;
    idZona: number;
    foto: File;
  }): Promise<{ reporte: ReporteModel | null; error: string | null }> {
    try {
      const formData = new FormData();
      formData.append('titulo', params.titulo.trim());
      formData.append('descripcion', params.descripcion.trim());
      formData.append('latitud', String(params.latitud));
      formData.append('longitud', String(params.longitud));
      formData.append('idZona', String(params.idZona));
      formData.append('foto', params.foto);

      const response = await postMultipart<Record<string, any>>('/api/reportes', formData, {
        requireAuth: true,
        timeoutMs: 60000,
      });

      if (response.success && response.data) {
        return { reporte: fromJson(response.data), error: null };
      }
      return { reporte: null, error: response.error };
    } catch (e) {
      return { reporte: null, error: `Error al crear reporte: ${e}` };
    }
  }

  /** Lista los reportes del usuario autenticado (con filtro opcional por estado) */
  async listarMisReportes(params?: {
    estado?: string;
  }): Promise<{ reportes: ReporteModel[] | null; error: string | null }> {
    try {
      const query = params?.estado && params.estado !== 'Todos'
        ? `?estado=${encodeURIComponent(params.estado)}`
        : '';
      const response = await apiGet<{ reportes?: Array<Record<string, any>> }>(
        `/api/mis-reportes${query}`,
        { requireAuth: true }
      );

      if (response.success && response.data) {
        const lista = response.data.reportes ?? [];
        const reportes = lista.map((r) => fromJson(r));
        return { reportes, error: null };
      }
      return { reportes: null, error: response.error };
    } catch (e) {
      return { reportes: null, error: `Error al cargar mis reportes: ${e}` };
    }
  }

  /** Obtiene el detalle de un reporte propio por ID */
  async obtenerMisReporte(id: number): Promise<{ reporte: ReporteModel | null; error: string | null }> {
    try {
      const response = await apiGet<Record<string, any>>(`/api/mis-reportes/${id}`, {
        requireAuth: true,
      });
      if (response.success && response.data) {
        return { reporte: fromJson(response.data), error: null };
      }
      return { reporte: null, error: response.error };
    } catch (e) {
      return { reporte: null, error: `Error al obtener el reporte: ${e}` };
    }
  }
}

export const reporteService = new ReporteService();