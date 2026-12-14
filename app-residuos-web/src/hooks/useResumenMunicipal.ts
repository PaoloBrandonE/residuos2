import { useCallback, useEffect, useState } from 'react';
import { monitoreoService } from '../services/monitoreoService';
import type { ResumenMunicipal } from '../models/monitoreoModels';

/**
 * useResumenMunicipal — hook del dashboard del Administrador Municipal.
 * Extrae la lógica de estado común (loading, error, refresh, última actualización).
 *
 * Espejo de useRootStats (Root) para el rol Administrador Municipalidad.
 * Consume monitoreoService.obtenerResumen() → 6 endpoints reales en paralelo.
 *
 * Uso:
 *   const { resumen, cargando, error, ultimaActualizacion, refrescar } = useResumenMunicipal();
 */

function horaActual(): string {
  const d = new Date();
  const h = String(d.getHours()).padStart(2, '0');
  const m = String(d.getMinutes()).padStart(2, '0');
  return `${h}:${m}`;
}

const RESUMEN_VACIO: ResumenMunicipal = {
  totalUsuarios: 0,
  totalRecolectores: 0,
  rutasActivas: 0,
  reportesPendientes: 0,
  alertasHoy: 0,
  residuosMesTon: 0,
  totalRecolectoresMonitoreo: 0,
  recolectoresEnLinea: 0,
};

export function useResumenMunicipal(autocargar = true, intervaloMs = 0) {
  const [resumen, setResumen] = useState<ResumenMunicipal>(RESUMEN_VACIO);
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);
  const [ultimaActualizacion, setUltimaActualizacion] = useState('');

  const refrescar = useCallback(async () => {
    setCargando(true);
    const { resumen: nuevo, error: nuevoError } = await monitoreoService.obtenerResumen();
    setResumen(nuevo);
    setError(nuevoError);
    setUltimaActualizacion(horaActual());
    setCargando(false);
  }, []);

  useEffect(() => {
    if (autocargar) refrescar();
  }, [autocargar, refrescar]);

  // Actualización dinámica de datos (polling) — opcional via intervaloMs
  useEffect(() => {
    if (intervaloMs <= 0) return;
    const id = setInterval(() => {
      refrescar();
    }, intervaloMs);
    return () => clearInterval(id);
  }, [intervaloMs, refrescar]);

  return { resumen, cargando, error, ultimaActualizacion, refrescar };
}