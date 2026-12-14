import { useState } from 'react';
import { useUnidades } from '../../hooks/useUnidades';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import AdminDataTable from '../../components/admin/AdminDataTable';
import type { UnidadSeguimientoModel } from '../../models/monitoreoModels';
import '../../components/admin/admin-data-table.css';
import '../../screens/dashboard/dashboard.css';

/**
 * Seguimiento de unidades — espejo de SeguimientoScreen (Flutter).
 * Lista de unidades con su estado y última ubicación. Tabla responsive
 * con búsqueda, filtro, paginación, estados vacíos, loading y error.
 * Consume: GET /api/unidades (useUnidades).
 */

function colorUnidad(u: UnidadSeguimientoModel): string {
  if (!u.estado) return 'rgba(255,255,255,0.35)';
  return u.ultimaUbicacion != null ? '#0EA5E9' : '#F59E0B';
}

function labelEstado(u: UnidadSeguimientoModel): string {
  if (!u.estado) return 'Inactiva';
  return u.ultimaUbicacion != null ? 'En línea' : 'Sin ubicación';
}

export default function AdminSeguimientoPage() {
  const { data: unidades, cargando, error, cargar } = useUnidades(true);
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const datosFiltrados = filtroEstado === 'Todos'
    ? unidades
    : unidades.filter((u) => {
        if (filtroEstado === 'Activas') return u.estado;
        if (filtroEstado === 'Inactivas') return !u.estado;
        if (filtroEstado === 'En línea') return u.estado && u.ultimaUbicacion != null;
        if (filtroEstado === 'Sin ubicación') return u.estado && u.ultimaUbicacion == null;
        return true;
      });

  const badge = (u: UnidadSeguimientoModel) => {
    const c = colorUnidad(u);
    return (
      <span style={{ padding: '4px 10px', borderRadius: 20, background: `${c}22`, color: c, fontSize: 10, fontWeight: 700, whiteSpace: 'nowrap' }}>
        {labelEstado(u)}
      </span>
    );
  };

  return (
    <AdminLayout activo="/admin/seguimiento">
      <AdminHeader titulo="Seguimiento de unidades" cargando={cargando} onRefrescar={cargar} />

      <AdminDataTable<UnidadSeguimientoModel>
        columnas={['Unidad', 'Código', 'Ruta', 'Estado']}
        data={datosFiltrados}
        cargando={cargando}
        error={error}
        onRefrescar={cargar}
        placeholderBusqueda="🔍 Buscar unidad o placa…"
        mensajeVacio="No hay unidades registradas"
        mensajeVacioFiltrado="No hay unidades con los filtros actuales"
        colorAcento="#F59E0B"
        filtros={() => (
          <select className="dat-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
            <option value="Todos">Todas</option>
            <option value="Activas">Activas</option>
            <option value="Inactivas">Inactivas</option>
            <option value="En línea">En línea</option>
            <option value="Sin ubicación">Sin ubicación</option>
          </select>
        )}
        buscar={(item, q) =>
          (item.nombre ?? '').toLowerCase().includes(q) ||
          item.codigo.toLowerCase().includes(q) ||
          (item.placa ?? '').toLowerCase().includes(q) ||
          (item.ruta?.nombre ?? '').toLowerCase().includes(q)
        }
        renderFila={(u) => [
          <div key="n" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <div style={{ width: 32, height: 32, borderRadius: 10, background: `${colorUnidad(u)}22`, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16 }}>
              🚛
            </div>
            <span style={{ fontWeight: 600, color: '#fff' }}>{u.nombre || u.codigo}</span>
          </div>,
          <span key="c" style={{ color: 'rgba(255,255,255,0.55)', fontSize: 11 }}>
            {u.codigo}{u.placa ? ` · ${u.placa}` : ''}
          </span>,
          <span key="r" style={{ color: 'rgba(255,255,255,0.55)', fontSize: 11 }}>
            {u.ruta?.nombre ?? 'Sin asignar'}
          </span>,
          badge(u),
        ]}
      />
    </AdminLayout>
  );
}