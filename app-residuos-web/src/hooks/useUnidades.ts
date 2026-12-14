import { useCallback, useEffect, useState } from 'react';
import { monitoreoService } from '../services/monitoreoService';
import type { UnidadSeguimientoModel } from '../models/monitoreoModels';

/**
 * MOCK temporal — datos de demostración mientras el backend se completa.
 * Se utiliza únicamente cuando la API no devuelve datos reales.
 * Cuando el backend comience a retornar información, estos datos se ignorarán automáticamente.
 */
const MOCK_UNIDADES: UnidadSeguimientoModel[] = [
  {
    idUnidad: 1,
    codigo: 'UNI-001',
    nombre: 'Compactadora Cusco Centro',
    placa: 'ABC-123',
    capacidadKg: 8000,
    colorHex: '#7c3aed',
    estado: true,
    ruta: { idRuta: 1, nombre: 'Ruta Centro Histórico' },
    ultimaUbicacion: { latitud: -13.516, longitud: -71.978, velocidadKmh: 25, registradoEn: new Date().toISOString() },
  },
  {
    idUnidad: 2,
    codigo: 'UNI-002',
    nombre: 'Recolectora Wanchaq',
    placa: 'DEF-456',
    capacidadKg: 6000,
    colorHex: '#10B981',
    estado: true,
    ruta: { idRuta: 2, nombre: 'Ruta Wanchaq' },
    ultimaUbicacion: { latitud: -13.522, longitud: -71.965, velocidadKmh: 15, registradoEn: new Date().toISOString() },
  },
  {
    idUnidad: 3,
    codigo: 'UNI-003',
    nombre: 'Compactadora San Sebastián',
    placa: 'GHI-789',
    capacidadKg: 7500,
    colorHex: '#F59E0B',
    estado: true,
    ruta: { idRuta: 3, nombre: 'Ruta San Sebastián' },
    ultimaUbicacion: null,
  },
  {
    idUnidad: 4,
    codigo: 'UNI-004',
    nombre: 'Recolectora Santiago',
    placa: 'JKL-012',
    capacidadKg: 5000,
    colorHex: '#EF4444',
    estado: true,
    ruta: { idRuta: 4, nombre: 'Ruta Santiago' },
    ultimaUbicacion: { latitud: -13.528, longitud: -71.983, velocidadKmh: 0, registradoEn: new Date(Date.now() - 3600000).toISOString() },
  },
  {
    idUnidad: 5,
    codigo: 'UNI-005',
    nombre: 'Compactadora San Jerónimo',
    placa: 'MNO-345',
    capacidadKg: 9000,
    colorHex: '#0EA5E9',
    estado: false,
    ruta: null,
    ultimaUbicacion: null,
  },
];

/**
 * useUnidades — hook para el módulo Seguimiento de unidades y Gestión de Unidades.
 * Carga la flota de unidades con su última ubicación reportada.
 * Si el backend no devuelve datos, usa MOCK temporal para demostración.
 *
 * Espejo de UnidadService.listarUnidades() (Flutter).
 * Consume monitoreoService.listarUnidades() → GET /api/unidades
 *
 * Uso:
 *   const { data, cargando, error, cargar } = useUnidades();
 */
export function useUnidades(autocargar = true) {
  const [data, setData] = useState<UnidadSeguimientoModel[]>([]);
  const [cargando, setCargando] = useState(autocargar);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const r = await monitoreoService.listarUnidades();
    if (r.error) {
      // Si hay error de backend, usar mock como fallback
      setError(r.error);
      setData(MOCK_UNIDADES);
    } else if (r.data.length === 0) {
      // Si el backend devolvió array vacío, usar mock temporal
      setData(MOCK_UNIDADES);
    } else {
      setData(r.data);
    }
    setCargando(false);
  }, []);

  useEffect(() => { if (autocargar) cargar(); }, [autocargar, cargar]);

  return { data, cargando, error, cargar };
}