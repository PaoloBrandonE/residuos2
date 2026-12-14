import { useCallback, useEffect, useState } from 'react';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import { apiGet } from '../../services/apiClient';

/**
 * Horarios de Recolección — consume GET /api/horarios (un solo query con JOINs).
 * Muestra tabla con: Ruta, Distrito/Zona, Día, Hora inicio, Hora fin,
 * Puntos de ruta, Referencia, Estado.
 *
 * Backend endpoint: GET /api/horarios
 *   - JOIN horarios → rutas → zonas → ruta_puntos
 */

interface ZonaInfo {
  idZona: number;
  nombre: string;
}

interface RutaHorario {
  idRuta: number;
  nombre: string;
  estado: boolean;
  zona: ZonaInfo | null;
  cantidadPuntos: number;
  referencia: string | null;
}

interface HorarioItem {
  idHorario: number;
  diaSemana: string;
  horaInicio: string;
  horaFin: string;
  ruta: RutaHorario | null;
}

const DIAS_SEMANA = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const ORDEN_DIAS: Record<string, number> = Object.fromEntries(DIAS_SEMANA.map((d, i) => [d, i]));

function formatHora(h: string): string {
  if (!h) return '—';
  const parts = h.split(':');
  return `${parts[0]}:${parts[1] ?? '00'}`;
}

export default function AdminHorariosPage() {
  const [horarios, setHorarios] = useState<HorarioItem[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busqueda, setBusqueda] = useState('');
  const [filtroDia, setFiltroDia] = useState('Todos');
  const [filtroDistrito, setFiltroDistrito] = useState('Todos');
  const [filtroEstado, setFiltroEstado] = useState<'todos' | 'activas' | 'inactivas'>('todos');

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    try {
      const response = await apiGet<{ horarios?: any[]; data?: any[] }>('/api/horarios', { requireAuth: true });
      if (response.success) {
        const raw = response.data?.horarios ?? response.data?.data ?? [];
        const items: HorarioItem[] = raw.map((h: any) => ({
          idHorario: h.idHorario,
          diaSemana: h.diaSemana ?? '',
          horaInicio: h.horaInicio ?? '',
          horaFin: h.horaFin ?? '',
          ruta: h.ruta ? {
            idRuta: h.ruta.idRuta,
            nombre: h.ruta.nombre ?? 'Sin nombre',
            estado: h.ruta.estado ?? true,
            zona: h.ruta.zona ?? null,
            cantidadPuntos: h.ruta.cantidadPuntos ?? 0,
            referencia: h.ruta.referencia ?? null,
          } : null,
        }));
        setHorarios(items);
      } else {
        setError(response.error ?? 'No se pudieron cargar los horarios');
      }
    } catch (e) {
      setError(`Error al cargar horarios: ${e}`);
    } finally {
      setCargando(false);
    }
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  // Extraer distritos únicos para el filtro
  const distritosUnicos = Array.from(
    new Set(horarios.map((h) => h.ruta?.zona?.nombre ?? '').filter(Boolean))
  ).sort();

  const q = busqueda.toLowerCase();
  const datosFiltrados = horarios.filter((h) => {
    const dia = h.diaSemana;
    const distrito = h.ruta?.zona?.nombre ?? '';
    const estado = h.ruta?.estado ?? true;

    if (filtroDia !== 'Todos' && dia !== filtroDia) return false;
    if (filtroDistrito !== 'Todos' && distrito !== filtroDistrito) return false;
    if (filtroEstado === 'activas' && !estado) return false;
    if (filtroEstado === 'inactivas' && estado) return false;
    if (q) {
      const nombre = (h.ruta?.nombre ?? '').toLowerCase();
      const ref = (h.ruta?.referencia ?? '').toLowerCase();
      if (!nombre.includes(q) && !distrito.toLowerCase().includes(q) && !ref.includes(q)) return false;
    }
    return true;
  });

  // Ordenar por día de la semana, luego hora inicio
  const datosOrdenados = [...datosFiltrados].sort((a, b) => {
    const ordenA = ORDEN_DIAS[a.diaSemana] ?? 99;
    const ordenB = ORDEN_DIAS[b.diaSemana] ?? 99;
    if (ordenA !== ordenB) return ordenA - ordenB;
    return (a.horaInicio ?? '').localeCompare(b.horaInicio ?? '');
  });

  return (
    <AdminLayout activo="/admin/horarios">
      <AdminHeader titulo="Horarios de Recolección" cargando={cargando} onRefrescar={cargar} />

      {/* Filtros */}
      <div className="mt-filtros">
        <input
          className="mt-search"
          placeholder="🔍 Buscar ruta, distrito o referencia…"
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
        <select className="mt-select" value={filtroDia} onChange={(e) => setFiltroDia(e.target.value)}>
          <option value="Todos">Todos los días</option>
          {DIAS_SEMANA.map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
        <select className="mt-select" value={filtroDistrito} onChange={(e) => setFiltroDistrito(e.target.value)}>
          <option value="Todos">Todos los distritos</option>
          {distritosUnicos.map((d) => <option key={d} value={d}>{d}</option>)}
        </select>
        <select className="mt-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value as any)}>
          <option value="todos">Todas las rutas</option>
          <option value="activas">Solo activas</option>
          <option value="inactivas">Solo inactivas</option>
        </select>
      </div>

      {/* Cargando */}
      {cargando && (
        <div className="mt-empty">
          <div className="mt-spinner" />
          <p>Cargando horarios…</p>
        </div>
      )}

      {/* Error */}
      {!cargando && error && (
        <div className="mt-empty">
          <p style={{ color: '#EF4444' }}>⚠️ {error}</p>
          <button className="mt-btn-refresh" onClick={cargar}>Reintentar</button>
        </div>
      )}

      {/* Tabla */}
      {!cargando && !error && (
        <div className="mt-table-wrapper">
          {datosOrdenados.length === 0 ? (
            <div className="mt-empty">
              <p>No se encontraron horarios con los filtros aplicados.</p>
            </div>
          ) : (
            <table className="mt-table">
              <thead>
                <tr>
                  <th>Ruta</th>
                  <th>Distrito</th>
                  <th>Día</th>
                  <th>Hora inicio</th>
                  <th>Hora fin</th>
                  <th>Puntos</th>
                  <th>Referencia</th>
                  <th>Estado</th>
                </tr>
              </thead>
              <tbody>
                {datosOrdenados.map((h) => (
                  <tr key={`${h.idHorario}-${h.ruta?.idRuta ?? 'x'}`}>
                    <td><span className="mt-ruta-name">🚛 {h.ruta?.nombre ?? 'Sin ruta'}</span></td>
                    <td><span className="mt-zona-name">📍 {h.ruta?.zona?.nombre ?? '—'}</span></td>
                    <td><span className="mt-dia">{h.diaSemana || '—'}</span></td>
                    <td><span className="mt-hora">{formatHora(h.horaInicio)}</span></td>
                    <td><span className="mt-hora">{formatHora(h.horaFin)}</span></td>
                    <td><span className="mt-puntos">{h.ruta?.cantidadPuntos ?? 0}</span></td>
                    <td><span className="mt-referencia" title={h.ruta?.referencia ?? ''}>{h.ruta?.referencia || '—'}</span></td>
                    <td>
                      <span className={`mt-badge-estado ${h.ruta?.estado ? 'mt-badge-activo' : 'mt-badge-inactivo'}`}>
                        {h.ruta?.estado ? '● Activa' : '● Inactiva'}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      )}
    </AdminLayout>
  );
}