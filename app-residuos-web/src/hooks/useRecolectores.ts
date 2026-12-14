import { useCallback, useEffect, useState } from 'react';
import { monitoreoService } from '../services/monitoreoService';
import type { RecolectorMonitoreoModel } from '../models/monitoreoModels';

/**
 * useRecolectores — hook para el módulo Monitoreo en tiempo real.
 * Carga la lista de recolectores con su última posición reportada.
 *
 * Espejo de RecolectorMonitorService.listar() (Flutter).
 * Consume monitoreoService.listarRecolectores() → GET /api/recolectores
 *
 * Uso:
 *   const { data, cargando, error, cargar } = useRecolectores();
 */
export function useRecolectores(autocargar = true) {
  const [data, setData] = useState<RecolectorMonitoreoModel[]>([]);
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const r = await monitoreoService.listarRecolectores();
    if (r.error) { setError(r.error); setData([]); } else { setData(r.data); }
    setCargando(false);
  }, []);

  useEffect(() => { if (autocargar) cargar(); }, [autocargar, cargar]);

  return { data, cargando, error, cargar };
}