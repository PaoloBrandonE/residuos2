import { useState } from 'react';
import { useRecolectores } from '../../hooks/useRecolectores';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import AdminDataTable from '../../components/admin/AdminDataTable';
import type { RecolectorMonitoreoModel } from '../../models/monitoreoModels';
import '../../components/admin/admin-data-table.css';
import '../../screens/dashboard/dashboard.css';

/**
 * Monitoreo en tiempo real — espejo de MonitoreoScreen (Flutter).
 * Lista de recolectores con última posición reportada. Tabla responsive
 * con búsqueda, filtro por estado, paginación, estados vacíos, loading y error.
 * Consume: GET /api/recolectores (useRecolectores → monitoreoService).
 */

function formatearFecha(fechaISO: string | null): string {
  if (!fechaISO) return 'Sin ubicación registrada';
  const fecha = new Date(fechaISO);
  if (isNaN(fecha.getTime())) return 'Sin ubicación registrada';
  const dd = String(fecha.getDate()).padStart(2, '0');
  const mm = String(fecha.getMonth() + 1).padStart(2, '0');
  const hh = String(fecha.getHours()).padStart(2, '0');
  const min = String(fecha.getMinutes()).padStart(2, '0');
  return `${dd}/${mm} ${hh}:${min}`;
}

function abrirMapa(r: RecolectorMonitoreoModel) {
  if (r.latitud == null || r.longitud == null) return;
  const url = `https://www.google.com/maps/search/?api=1&query=${r.latitud},${r.longitud}`;
  window.open(url, '_blank', 'noopener,noreferrer');
}

export default function AdminMonitoreoPage() {
  const { data: recolectores, cargando, error, cargar } = useRecolectores(true);
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const datosFiltrados = filtroEstado === 'Todos'
    ? recolectores
    : recolectores.filter((r) =>
        filtroEstado === 'En línea'
          ? r.latitud != null && r.longitud != null
          : r.latitud == null || r.longitud == null
      );

  const badgeEstado = (r: RecolectorMonitoreoModel) => {
    const tiene = r.latitud != null && r.longitud != null;
    const color = tiene ? '#10B981' : '#F59E0B';
    return (
      <span style={{ padding: '4px 10px', borderRadius: 20, background: `${color}22`, color, fontSize: 10, fontWeight: 700, whiteSpace: 'nowrap' }}>
        {tiene ? '● En línea' : '● Sin ubicación'}
      </span>
    );
  };

  return (
    <AdminLayout activo="/admin/monitoreo">
      <AdminHeader titulo="Monitoreo de recolectores" cargando={cargando} onRefrescar={cargar} />

      <AdminDataTable<RecolectorMonitoreoModel>
        columnas={['Recolector', 'Email', 'Última ubicación', 'Coordenadas', 'Estado', 'Acción']}
        data={datosFiltrados}
        cargando={cargando}
        error={error}
        onRefrescar={cargar}
        placeholderBusqueda="🔍 Buscar recolector o email…"
        mensajeVacio="No hay recolectores registrados"
        mensajeVacioFiltrado="No hay recolectores con los filtros actuales"
        colorAcento="#6B21A8"
        filtros={() => (
          <select className="dat-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
            <option value="Todos">Todos</option>
            <option value="En línea">En línea</option>
            <option value="Sin ubicación">Sin ubicación</option>
          </select>
        )}
        buscar={(item, q) =>
          item.nombre.toLowerCase().includes(q) ||
          item.email.toLowerCase().includes(q)
        }
        renderFila={(r) => [
          <div key="n" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            {r.avatarUrl ? (
              <img src={r.avatarUrl} alt="" style={{ width: 30, height: 30, borderRadius: '50%', objectFit: 'cover' }} />
            ) : (
              <div style={{ width: 30, height: 30, borderRadius: '50%', background: 'rgba(255,255,255,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 13 }}>
                {r.nombre.charAt(0).toUpperCase()}
              </div>
            )}
            <span style={{ fontWeight: 600, color: '#fff' }}>{r.nombre}</span>
          </div>,
          <span key="e" style={{ color: 'rgba(255,255,255,0.55)' }}>{r.email}</span>,
          <span key="f" style={{ color: 'rgba(255,255,255,0.5)', fontSize: 11 }}>{formatearFecha(r.actualizadaEn)}</span>,
          <span key="c" style={{ color: 'rgba(255,255,255,0.45)', fontSize: 11 }}>
            {r.latitud != null && r.longitud != null
              ? `${r.latitud.toFixed(4)}, ${r.longitud.toFixed(4)}`
              : '—'}
          </span>,
          badgeEstado(r),
          r.latitud != null && r.longitud != null ? (
            <button
              key="m"
              onClick={() => abrirMapa(r)}
              style={{
                padding: '6px 12px',
                borderRadius: 8,
                border: '1px solid rgba(14,165,233,0.4)',
                background: 'rgba(14,165,233,0.12)',
                color: '#38BDF8',
                fontSize: 11,
                fontWeight: 600,
                cursor: 'pointer',
                fontFamily: 'inherit',
              }}
            >
              🗺️ Ver mapa
            </button>
          ) : (
            <span key="m" style={{ fontSize: 11, color: 'rgba(255,255,255,0.3)' }}>—</span>
          ),
        ]}
      />
    </AdminLayout>
  );
}