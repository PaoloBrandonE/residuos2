import { useCallback, useEffect, useState } from 'react';
import { administradorService } from '../services/administradorService';
import type { AdministradorModel } from '../models/administradorModels';

export function useAdministradores(autocargar = true) {
  const [data, setData] = useState<AdministradorModel[]>([]);
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const r = await administradorService.listar();
    if (r.error) { setError(r.error); setData([]); } else { setData(r.data ?? []); }
    setCargando(false);
  }, []);

  useEffect(() => { if (autocargar) cargar(); }, [autocargar, cargar]);

  return { data, cargando, error, cargar };
}