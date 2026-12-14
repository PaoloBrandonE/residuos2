import { useCallback, useEffect, useState } from 'react';
import { rootService, type RootResumen } from '../services/rootService';

/**
 * useRootStats — hook reutilizable para consumir el resumen del dashboard
 * administrativo (Root). Extrae la lógica de estado común:
 *   - Loading (cargando)
 *   - Error state (error)
 *   - Refresh (recargar/refrescar)
 *   - Última actualización (ultimaActualizacion)
 *
 * Consume los endpoints existentes vía rootService:
 *   - GET /api/estadisticas/usuarios
 *   - GET /api/estadisticas/rutas
 *
 * Uso:
 *   const { resumen, cargando, error, ultimaActualizacion, refrescar } = useRootStats();
 */

function horaActual(): string {
  const d = new Date();
  const h = String(d.getHours()).padStart(2, '0');
  const m = String(d.getMinutes()).padStart(2, '0');
  return `${h}:${m}`;
}

export function useRootStats(autocargar = true) {
  const [resumen, setResumen] = useState<RootResumen>({
    totalUsuarios: 0,
    rutasActivas: 0,
  });
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);
  const [ultimaActualizacion, setUltimaActualizacion] = useState('');

  const refrescar = useCallback(async () => {
    setCargando(true);
    const { resumen: nuevo, error: nuevoError } = await rootService.obtenerResumen();
    setResumen(nuevo);
    setError(nuevoError);
    setUltimaActualizacion(horaActual());
    setCargando(false);
  }, []);

  useEffect(() => {
    if (autocargar) {
      refrescar();
    }
  }, [autocargar, refrescar]);

  return { resumen, cargando, error, ultimaActualizacion, refrescar };
}