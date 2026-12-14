import { apiGet } from './apiClient';

export interface RutasHorario {
  idRuta: number;
  nombre: string;
  descripcion: string | null;
  estado: boolean;
  zona: { idZona: number; nombre: string } | null;
}

export interface HorarioRuta {
  idHorario: number;
  diaSemana: string;
  horaInicio: string;
  horaFin: string;
}

export interface RutaDetalle extends RutasHorario {
  puntos: Array<{ idPunto: number; latitud: number; longitud: number; ordenRecorrido: number }>;
  horarios: HorarioRuta[];
}

/** Servicio para el módulo Horarios — consume el backend existente. */
class HorarioService {
  /** GET /api/rutas (público) */
  async listarRutas(): Promise<{ rutas: RutasHorario[] | null; error: string | null }> {
    try {
      const response = await apiGet<{ rutas?: Array<Record<string, any>> }>('/api/rutas');
      if (response.success && response.data) {
        const rutas = (response.data.rutas ?? []).map((r) => ({
          idRuta: r['idRuta'] ?? 0,
          nombre: r['nombre'] ?? '',
          descripcion: r['descripcion'] ?? null,
          estado: r['estado'] ?? true,
          zona: r['zona'] ?? null,
        }));
        return { rutas, error: null };
      }
      return { rutas: null, error: response.error };
    } catch (e) {
      return { rutas: null, error: `Error al cargar rutas: ${e}` };
    }
  }

  /** GET /api/rutas/:id (público) — incluye horarios */
  async obtenerRutaConHorarios(id: number): Promise<{ ruta: RutaDetalle | null; error: string | null }> {
    try {
      const response = await apiGet<Record<string, any>>(`/api/rutas/${id}`);
      if (response.success && response.data) {
        const r = response.data;
        return {
          ruta: {
            idRuta: r['idRuta'] ?? 0,
            nombre: r['nombre'] ?? '',
            descripcion: r['descripcion'] ?? null,
            estado: r['estado'] ?? true,
            zona: r['zona'] ?? null,
            puntos: r['puntos'] ?? [],
            horarios: (r['horarios'] ?? []).map((h: Record<string, any>) => ({
              idHorario: h['idHorario'] ?? 0,
              diaSemana: h['diaSemana'] ?? h['dia_semana'] ?? '',
              horaInicio: h['horaInicio'] ?? h['hora_inicio'] ?? '',
              horaFin: h['horaFin'] ?? h['hora_fin'] ?? '',
            })),
          },
          error: null,
        };
      }
      return { ruta: null, error: response.error };
    } catch (e) {
      return { ruta: null, error: `Error al cargar la ruta: ${e}` };
    }
  }
}

export const horarioService = new HorarioService();