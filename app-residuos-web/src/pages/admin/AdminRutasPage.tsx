import { useCallback, useEffect, useState } from 'react';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import AdminDataTable from '../../components/admin/AdminDataTable';
import { horarioService } from '../../services/horarioService';
import type { RutaDetalle } from '../../services/horarioService';
import '../../components/admin/admin-data-table.css';
import '../../screens/dashboard/dashboard.css';

/**
 * Gestión de Rutas — espejo de GestionRutasScreen (Flutter).
 * Lista rutas con tabla responsive, búsqueda, filtro por estado,
 * paginación, estados vacíos, loading y error.
 * Consume: GET /api/rutas y GET /api/rutas/:id (existentes).
 */

function formatHora(h: string): string {
  if (!h) return '—';
  const [hh, mm] = h.split(':');
  return `${hh}:${mm ?? '00'}`;
}

export default function AdminRutasPage() {
  const [rutas, setRutas] = useState<RutaDetalle[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const { rutas: lista, error } = await horarioService.listarRutas();
    if (error || !lista) {
      setError(error ?? 'No se pudieron cargar las rutas');
      setCargando(false);
      return;
    }
    const detalles = await Promise.all(
      lista.map(async (r) => {
        const { ruta } = await horarioService.obtenerRutaConHorarios(r.idRuta);
        return ruta;
      })
    );
    setRutas(detalles.filter((r): r is RutaDetalle => r != null));
    setCargando(false);
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const datosFiltrados = filtroEstado === 'Todos'
    ? rutas
    : rutas.filter((r) => (filtroEstado === 'Activa' ? r.estado : !r.estado));

  const badgeActiva = (activa: boolean) => (
    <span
      style={{
        padding: '4px 10px',
        borderRadius: 20,
        background: activa ? 'rgba(16,185,129,0.15)' : 'rgba(245,158,11,0.15)',
        color: activa ? '#10B981' : '#F59E0B',
        fontSize: 10,
        fontWeight: 700,
        whiteSpace: 'nowrap',
      }}
    >
      {activa ? '● Activa' : '● Inactiva'}
    </span>
  );

  return (
    <AdminLayout activo="/admin/rutas">
      <AdminHeader titulo="Gestión de Rutas" cargando={cargando} onRefrescar={cargar} />

      <AdminDataTable<RutaDetalle>
        columnas={['Ruta', 'Distrito', 'Horarios', 'Estado']}
        data={datosFiltrados}
        cargando={cargando}
        error={error}
        onRefrescar={cargar}
        placeholderBusqueda="🔍 Buscar ruta o distrito…"
        mensajeVacio="No hay rutas registradas"
        mensajeVacioFiltrado="No hay rutas con los filtros actuales"
        colorAcento="#0EA5E9"
        filtros={() => (
          <select className="dat-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
            <option value="Todos">Todas</option>
            <option value="Activa">Activas</option>
            <option value="Inactiva">Inactivas</option>
          </select>
        )}
        buscar={(item, q) =>
          item.nombre.toLowerCase().includes(q) ||
          (item.zona?.nombre ?? '').toLowerCase().includes(q)
        }
        renderFila={(r) => [
          <div key="n" style={{ minWidth: 0 }}>
            <div style={{ fontWeight: 600, color: '#fff', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 200 }}>
              🛣️ {r.nombre}
            </div>
            {r.descripcion && (
              <div style={{ fontSize: 11, color: 'rgba(255,255,255,0.4)', maxWidth: 200, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                {r.descripcion}
              </div>
            )}
          </div>,
          <span key="z" style={{ color: 'rgba(255,255,255,0.6)' }}>📍 {r.zona?.nombre ?? 'Sin distrito'}</span>,
          <div key="h" style={{ minWidth: 140 }}>
            {r.horarios.length === 0 ? (
              <span style={{ fontSize: 11, color: 'rgba(255,255,255,0.35)' }}>Sin horarios</span>
            ) : (
              r.horarios.slice(0, 2).map((h) => (
                <div key={h.idHorario} style={{ fontSize: 11, color: 'rgba(255,255,255,0.6)', whiteSpace: 'nowrap' }}>
                  {h.diaSemana}: {formatHora(h.horaInicio)} - {formatHora(h.horaFin)}
                </div>
              ))
            )}
            {r.horarios.length > 2 && (
              <div style={{ fontSize: 10, color: 'rgba(255,255,255,0.3)' }}>+{r.horarios.length - 2} más</div>
            )}
          </div>,
          badgeActiva(r.estado),
        ]}
      />
    </AdminLayout>
  );
}