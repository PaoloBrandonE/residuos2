import { useCallback, useEffect, useState } from 'react';
import { municipalidadService } from '../services/municipalidadService';
import type { MunicipalidadModel } from '../models/municipalidadModels';

export function useMunicipalidades(autocargar = true) {
  const [data, setData] = useState<MunicipalidadModel[]>([]);
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const r = await municipalidadService.listar();
    if (r.error) { setError(r.error); setData([]); } else { setData(r.data ?? []); }
    setCargando(false);
  }, []);

  useEffect(() => { if (autocargar) cargar(); }, [autocargar, cargar]);

  return { data, cargando, error, cargar };
}