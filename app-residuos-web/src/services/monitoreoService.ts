import { apiGet } from './apiClient';
import {
  type EstadisticasUsuariosModel,
  type EstadisticasRutasModel,
  type EstadisticasResiduosModel,
  type EstadisticasAlertasModel,
  type ResumenMunicipal,
  type RecolectorMonitoreoModel,
  type UnidadSeguimientoModel,
  type UbicacionModel,
  fromEstadisticasUsuarios,
  fromEstadisticasRutas,
  fromEstadisticasResiduos,
  fromEstadisticasAlertas,
  fromRecolector,
  fromUnidad,
  fromUbicacion,
  hasUbicacion,
} from '../models/monitoreoModels';

/**
 * MonitoreoService — espejo de EstadisticasService + RecolectorMonitorService
 * + UnidadService (Flutter). Consume los endpoints reales del backend:
 *
 *   Estadísticas:
 *     - GET /api/estadisticas/usuarios
 *     - GET /api/estadisticas/rutas
 *     - GET /api/estadisticas/residuos?desde=&hasta=
 *     - GET /api/estadisticas/alertas
 *
 *   Monitoreo:
 *     - GET /api/recolectores
 *     - GET /api/unidades
 *     - GET /api/unidades/:id/ubicacion
 *     - GET /api/unidades/:id/historial
 */

// ── Fechas ─────────────────────────────────────────────────
function fechaInicioMes(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-01`;
}

function hoyISO(): string {
  const d = new Date();
  return d.toISOString().split('T')[0];
}

// ── Helpers ────────────────────────────────────────────────
function extraerLista(response: Record<string, any>, clave: string): Array<Record<string, any>> {
  if (Array.isArray(response[clave])) return response[clave] as Array<Record<string, any>>;
  if (Array.isArray(response)) return response as Array<Record<string, any>>;
  return [];
}

function extraerUno<T>(response: Record<string, any>, clave: string, from: (j: Record<string, any>) => T): T | null {
  const raw = response[clave] ?? response;
  if (raw && typeof raw === 'object') return from(raw as Record<string, any>);
  return null;
}

class MonitoreoService {
  // ── Estadísticas ─────────────────────────────────────────
  async obtenerEstadisticasUsuarios(): Promise<{
    data: EstadisticasUsuariosModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/estadisticas/usuarios', { requireAuth: true });
      if (response.success && response.data) return { data: fromEstadisticasUsuarios(response.data), error: null };
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de usuarios: ${e}` };
    }
  }

  async obtenerEstadisticasRutas(): Promise<{
    data: EstadisticasRutasModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/estadisticas/rutas', { requireAuth: true });
      if (response.success && response.data) return { data: fromEstadisticasRutas(response.data), error: null };
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de rutas: ${e}` };
    }
  }

  async obtenerEstadisticasResiduos(opts: { desde?: string; hasta?: string } = {}): Promise<{
    data: EstadisticasResiduosModel | null;
    error: string | null;
  }> {
    try {
      const queryParameters: Record<string, string> = {};
      if (opts.desde) queryParameters['desde'] = opts.desde;
      if (opts.hasta) queryParameters['hasta'] = opts.hasta;
      const response = await apiGet<Record<string, any>>('/api/estadisticas/residuos', {
        requireAuth: true,
        queryParameters: Object.keys(queryParameters).length ? queryParameters : undefined,
      });
      if (response.success && response.data) return { data: fromEstadisticasResiduos(response.data), error: null };
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de residuos: ${e}` };
    }
  }

  async obtenerEstadisticasAlertas(): Promise<{
    data: EstadisticasAlertasModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/estadisticas/alertas', { requireAuth: true });
      if (response.success && response.data) return { data: fromEstadisticasAlertas(response.data), error: null };
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de alertas: ${e}` };
    }
  }

  // ── Monitoreo de recolectores ────────────────────────────
  async listarRecolectores(): Promise<{
    data: RecolectorMonitoreoModel[];
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/recolectores', { requireAuth: true });
      if (response.success && response.data) {
        const items = extraerLista(response.data, 'recolectores').map(fromRecolector);
        return { data: items, error: null };
      }
      return { data: [], error: response.error };
    } catch (e) {
      return { data: [], error: `Error al cargar recolectores: ${e}` };
    }
  }

  // ── Seguimiento de unidades ──────────────────────────────
  async listarUnidades(): Promise<{
    data: UnidadSeguimientoModel[];
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/unidades', { requireAuth: true });
      if (response.success && response.data) {
        const items = extraerLista(response.data, 'unidades').map(fromUnidad);
        return { data: items, error: null };
      }
      return { data: [], error: response.error };
    } catch (e) {
      return { data: [], error: `Error al listar unidades: ${e}` };
    }
  }

  async obtenerUltimaUbicacion(unidadId: number): Promise<{
    data: UbicacionModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>(`/api/unidades/${unidadId}/ubicacion`, { requireAuth: true });
      if (response.success && response.data) {
        return { data: extraerUno(response.data, 'ubicacion', fromUbicacion), error: null };
      }
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener última ubicación: ${e}` };
    }
  }

  async obtenerHistorial(unidadId: number, opts: { desde?: string; hasta?: string; limit?: number } = {}): Promise<{
    data: UbicacionModel[];
    error: string | null;
  }> {
    try {
      const queryParameters: Record<string, string> = {};
      if (opts.desde) queryParameters['desde'] = opts.desde;
      if (opts.hasta) queryParameters['hasta'] = opts.hasta;
      if (opts.limit != null) queryParameters['limit'] = String(opts.limit);
      const response = await apiGet<Record<string, any>>(`/api/unidades/${unidadId}/historial`, {
        requireAuth: true,
        queryParameters: Object.keys(queryParameters).length ? queryParameters : undefined,
      });
      if (response.success && response.data) {
        const items = extraerLista(response.data, 'historial').map(fromUbicacion);
        return { data: items, error: null };
      }
      return { data: [], error: response.error };
    } catch (e) {
      return { data: [], error: `Error al obtener historial de ubicaciones: ${e}` };
    }
  }

  // ── Resumen del dashboard municipal ──────────────────────
  /** Resumen combinado — espejo de EstadisticasService.obtenerResumen (Flutter) */
  async obtenerResumen(): Promise<{ resumen: ResumenMunicipal; error: string | null }> {
    const resultados = await Promise.allSettled([
      this.obtenerEstadisticasUsuarios(),
      this.obtenerEstadisticasRutas(),
      this.obtenerEstadisticasResiduos({ desde: fechaInicioMes(), hasta: hoyISO() }),
      this.obtenerEstadisticasAlertas(),
      this.listarRecolectores(),
    ]);

    const usuarios = resultados[0].status === 'fulfilled' ? resultados[0].value.data : null;
    const rutas = resultados[1].status === 'fulfilled' ? resultados[1].value.data : null;
    const residuos = resultados[2].status === 'fulfilled' ? resultados[2].value.data : null;
    const alertas = resultados[3].status === 'fulfilled' ? resultados[3].value.data : null;
    const recolectores = resultados[4].status === 'fulfilled' ? resultados[4].value.data : [];

    const errores: string[] = [];
    for (const r of resultados) {
      if (r.status === 'fulfilled' && r.value.error != null) {
        errores.push(r.value.error);
      }
    }
    const errorFinal = errores.filter(Boolean).join(' · ') || null;

    const rol = (nombre: string) =>
      usuarios?.usuariosPorRol.filter((x) => x.nombre === nombre).reduce((s, x) => s + x.total, 0) ?? 0;

    return {
      resumen: {
        totalUsuarios: usuarios?.totalUsuarios ?? 0,
        totalRecolectores: rol('Recolector'),
        rutasActivas: rutas?.rutasActivas ?? 0,
        reportesPendientes: residuos?.reportesCiudadanos.porEstado
          .filter((x) => x.nombre === 'Pendiente')
          .reduce((s, x) => s + x.total, 0) ?? 0,
        alertasHoy: alertas?.hoy ?? 0,
        residuosMesTon: (residuos?.totalKg ?? 0) / 1000,
        totalRecolectoresMonitoreo: recolectores.length,
        recolectoresEnLinea: recolectores.filter((r) => hasUbicacion(r)).length,
      },
      error: errorFinal,
    };
  }
}

export const monitoreoService = new MonitoreoService();