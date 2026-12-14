import { apiGet } from './apiClient';

/**
 * Servicio del Rol Root — espejo de EstadisticasService (Flutter).
 * Endpoints consumidos:
 *   - GET /api/estadisticas/usuarios (autenticado)
 *   - GET /api/estadisticas/rutas (autenticado)
 */

/** Estadísticas de usuarios — espejo de EstadisticasUsuariosModel (Flutter) */
export interface EstadisticasUsuariosModel {
  totalUsuarios: number;
  usuariosActivos: number;
  usuariosInactivos: number;
  usuariosPorRol: Array<{ nombre: string; total: number }>;
}

/** Estadísticas de rutas — espejo de EstadisticasRutasModel (Flutter) */
export interface EstadisticasRutasModel {
  totalRutas: number;
  rutasActivas: number;
  rutasInactivas: number;
}

/** Resumen del dashboard Root */
export interface RootResumen {
  totalUsuarios: number;
  rutasActivas: number;
}

function fromUsuarios(json: Record<string, any>): EstadisticasUsuariosModel {
  const d = json['usuarios'] ?? json;
  return {
    totalUsuarios:
      (d?.['total'] as number) ?? (d?.['totalUsuarios'] as number) ?? 0,
    usuariosActivos:
      (d?.['activos'] as number) ?? (d?.['usuariosActivos'] as number) ?? 0,
    usuariosInactivos:
      (d?.['inactivos'] as number) ?? (d?.['usuariosInactivos'] as number) ?? 0,
    usuariosPorRol: ((d?.['porRol'] ?? d?.['usuariosPorRol']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ nombre: String(x['nombre'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
  };
}

function fromRutas(json: Record<string, any>): EstadisticasRutasModel {
  return {
    totalRutas: (json['total'] as number) ?? (json['totalRutas'] as number) ?? 0,
    rutasActivas: (json['activas'] as number) ?? (json['rutasActivas'] as number) ?? 0,
    rutasInactivas: (json['inactivas'] as number) ?? (json['rutasInactivas'] as number) ?? 0,
  };
}

/** Servicio del Rol Root — mismo patrón que reporteService */
class RootService {
  /** Obtiene las estadísticas de usuarios desde GET /api/estadisticas/usuarios */
  async obtenerEstadisticasUsuarios(): Promise<{
    data: EstadisticasUsuariosModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/estadisticas/usuarios', {
        requireAuth: true,
      });
      if (response.success && response.data) {
        return { data: fromUsuarios(response.data), error: null };
      }
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de usuarios: ${e}` };
    }
  }

  /** Obtiene las estadísticas de rutas desde GET /api/estadisticas/rutas */
  async obtenerEstadisticasRutas(): Promise<{
    data: EstadisticasRutasModel | null;
    error: string | null;
  }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/estadisticas/rutas', {
        requireAuth: true,
      });
      if (response.success && response.data) {
        return { data: fromRutas(response.data), error: null };
      }
      return { data: null, error: response.error };
    } catch (e) {
      return { data: null, error: `Error al obtener estadísticas de rutas: ${e}` };
    }
  }

  /**
   * Obtiene el resumen del dashboard Root.
   * - Usuarios: GET /api/estadisticas/usuarios
   * - Rutas activas: GET /api/estadisticas/rutas
   * Si cualquiera falla, continúa con el valor por defecto (0) y reporta el error.
   */
  async obtenerResumen(): Promise<{ resumen: RootResumen; error: string | null }> {
    const [usuariosRes, rutasRes] = await Promise.all([
      this.obtenerEstadisticasUsuarios(),
      this.obtenerEstadisticasRutas(),
    ]);

    const errores = [usuariosRes.error, rutasRes.error].filter(Boolean).join(' · ') || null;

    return {
      resumen: {
        totalUsuarios: usuariosRes.data?.totalUsuarios ?? 0,
        rutasActivas: rutasRes.data?.rutasActivas ?? 0,
      },
      error: errores,
    };
  }
}

export const rootService = new RootService();