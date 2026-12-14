import { useState } from 'react';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import AdminDataTable from '../../components/admin/AdminDataTable';
import { useUnidades } from '../../hooks/useUnidades';
import type { UnidadSeguimientoModel } from '../../models/monitoreoModels';
import '../../components/admin/admin-data-table.css';
import '../../screens/dashboard/dashboard.css';

/**
 * Gestión de Unidades — espejo de GestionUnidadesScreen (Flutter).
 * Lista la flota con tabla responsive, búsqueda, filtro, paginación,
 * estados vacíos, loading y error.
 * Consume: GET /api/unidades (existente).
 */

function colorEstado(u: UnidadSeguimientoModel): string {
  if (!u.estado) return 'rgba(255,255,255,0.35)';
  return u.ultimaUbicacion != null ? '#10B981' : '#F59E0B';
}

function labelEstado(u: UnidadSeguimientoModel): string {
  if (!u.estado) return 'Inactiva';
  return u.ultimaUbicacion != null ? 'En línea' : 'Sin ubicación';
}

function formatCapacidad(kg: number | null | undefined): string {
  if (kg == null) return '—';
  return new Intl.NumberFormat('es-PE').format(kg);
}

export default function AdminUnidadesPage() {
  const { data: unidades, cargando, error, cargar } = useUnidades(true);
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const datosFiltrados = filtroEstado === 'Todos'
    ? unidades
    : unidades.filter((u) => {
        if (filtroEstado === 'Activas') return u.estado;
        if (filtroEstado === 'Inactivas') return !u.estado;
        if (filtroEstado === 'En línea') return u.estado && u.ultimaUbicacion != null;
        return true;
      });

  const badge = (u: UnidadSeguimientoModel) => {
    const c = colorEstado(u);
    return (
      <span style={{ padding: '4px 10px', borderRadius: 20, background: `${c}22`, color: c, fontSize: 10, fontWeight: 700, whiteSpace: 'nowrap' }}>
        {labelEstado(u)}
      </span>
    );
  };

  return (
    <AdminLayout activo="/admin/unidades">
      <AdminHeader titulo="Gestión de Unidades" cargando={cargando} onRefrescar={cargar} />

      <AdminDataTable<UnidadSeguimientoModel>
        columnas={['Unidad', 'Código / Placa', 'Capacidad', 'Ruta', 'Estado']}
        data={datosFiltrados}
        cargando={cargando}
        error={error}
        onRefrescar={cargar}
        placeholderBusqueda="🔍 Buscar unidad, código, placa o ruta…"
        mensajeVacio="No hay unidades registradas"
        mensajeVacioFiltrado="No hay unidades con los filtros actuales"
        colorAcento="#F97316"
        filtros={() => (
          <select className="dat-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
            <option value="Todos">Todas</option>
            <option value="Activas">Activas</option>
            <option value="Inactivas">Inactivas</option>
            <option value="En línea">En línea</option>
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
            <div style={{ width: 32, height: 32, borderRadius: 10, background: 'rgba(255,255,255,0.08)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16 }}>
              🚚
            </div>
            <span style={{ fontWeight: 600, color: '#fff' }}>{u.nombre || u.codigo}</span>
          </div>,
          <span key="c" style={{ color: 'rgba(255,255,255,0.55)', fontSize: 11 }}>
            {u.codigo}{u.placa ? ` · ${u.placa}` : ''}
          </span>,
          <span key="cap" style={{ color: 'rgba(255,255,255,0.6)', fontSize: 11 }}>
            {formatCapacidad(u.capacidadKg)} kg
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