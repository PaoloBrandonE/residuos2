import { useCallback, useEffect, useMemo, useState } from 'react';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import AdminDataTable from '../../components/admin/AdminDataTable';
import { apiGet, apiPatch } from '../../services/apiClient';
import type { ReporteModel } from '../../services/reporteService';
import '../../components/admin/admin-data-table.css';
import '../../screens/dashboard/dashboard.css';

/**
 * Reportes Administrativos — espejo de ReportesAdminScreen (Flutter).
 * Lista todos los reportes ciudadanos con tabla responsive, búsqueda,
 * filtro por estado, paginación, estados vacíos, loading y error.
 * Consume: GET /api/reportes (admin) y PATCH /api/reportes/:id/estado.
 */

interface ReporteAdmin extends ReporteModel {
  estadoId?: number | null;
  zonaId?: number | null;
}

function colorEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso': return '#0EA5E9';
    case 'Atendido':
    case 'Resuelto': return '#10B981';
    case 'Rechazado': return '#EF4444';
    default: return '#F59E0B';
  }
}

function iconoEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso': return '🔄';
    case 'Atendido':
    case 'Resuelto': return '✅';
    case 'Rechazado': return '❌';
    default: return '⏳';
  }
}

function formatoFecha(iso: string): string {
  try {
    const d = new Date(iso);
    return `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')} ${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
  } catch {
    return iso;
  }
}

function fromReporteJson(json: Record<string, any>): ReporteAdmin {
  return {
    id: (json['idReporte'] ?? json['id'] ?? 0) as number,
    titulo: json['titulo'] ?? '',
    descripcion: json['descripcion'] ?? '',
    latitud: (json['latitud'] as number | null) ?? 0,
    longitud: (json['longitud'] as number | null) ?? 0,
    fotoUrl: json['fotoUrl'] ?? json['foto_url'] ?? null,
    estado: json['estado'] ?? 'Pendiente',
    estadoId: json['estadoId'] ?? json['estado_id'] ?? null,
    zona: json['zona'] ?? null,
    zonaId: json['zonaId'] ?? json['zona_id'] ?? null,
    createdAt: json['createdAt'] ?? json['created_at'] ?? new Date().toISOString(),
  };
}

const ESTADOS = ['Pendiente', 'En Proceso', 'Atendido', 'Rechazado'];

export default function AdminReportesPage() {
  const [reportes, setReportes] = useState<ReporteAdmin[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [filtroEstado, setFiltroEstado] = useState('Todos');

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    try {
      const response = await apiGet<Record<string, any>>('/api/reportes', { requireAuth: true });
      if (response.success && response.data) {
        const lista = (response.data.reportes ?? response.data.data ?? []) as Array<Record<string, any>>;
        setReportes(lista.map(fromReporteJson));
      } else {
        setError(response.error ?? 'No se pudieron cargar los reportes');
      }
    } catch (e) {
      setError(`Error al cargar reportes: ${e}`);
    } finally {
      setCargando(false);
    }
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const cambiarEstado = async (r: ReporteAdmin, nuevo: string) => {
    if (!window.confirm(`¿Cambiar de "${r.estado}" a "${nuevo}"?`)) return;
    const response = await apiPatch<Record<string, any>>(
      `/api/reportes/${r.id}/estado`,
      { estado: nuevo },
      { requireAuth: true }
    );
    if (response.success) {
      cargar();
    } else {
      window.alert(`Error: ${response.error ?? 'No se pudo actualizar el estado'}`);
    }
  };

  // Filtrar por estado en memoria (el AdminDataTable aplica búsqueda + paginación)
  const datosFiltrados = useMemo(() => {
    if (filtroEstado === 'Todos') return reportes;
    return reportes.filter((r) => r.estado === filtroEstado);
  }, [reportes, filtroEstado]);

  const badgeEstado = (estado: string) => {
    const c = colorEstado(estado);
    return (
      <span style={{ padding: '4px 10px', borderRadius: 20, background: `${c}22`, color: c, fontSize: 10, fontWeight: 700, whiteSpace: 'nowrap' }}>
        {iconoEstado(estado)} {estado}
      </span>
    );
  };

  return (
    <AdminLayout activo="/admin/reportes">
      <AdminHeader titulo="Reportes Administrativos" cargando={cargando} onRefrescar={cargar} />

      <AdminDataTable<ReporteAdmin>
        columnas={['ID', 'Título', 'Zona', 'Estado', 'Fecha', 'Acción']}
        data={datosFiltrados}
        cargando={cargando}
        error={error}
        onRefrescar={cargar}
        placeholderBusqueda="🔍 Buscar por título, descripción o zona…"
        mensajeVacio="No hay reportes registrados"
        mensajeVacioFiltrado="No hay reportes con los filtros actuales"
        colorAcento="#10B981"
        filtros={() => (
          <select className="dat-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
            <option value="Todos">Todos los estados</option>
            {ESTADOS.map((s) => <option key={s} value={s}>{s}</option>)}
          </select>
        )}
        buscar={(item, q) =>
          (item.titulo ?? '').toLowerCase().includes(q) ||
          (item.descripcion ?? '').toLowerCase().includes(q) ||
          (item.zona ?? '').toLowerCase().includes(q)
        }
        renderFila={(r) => [
          <span key="id" style={{ color: 'rgba(255,255,255,0.35)', fontSize: 11 }}>#{r.id}</span>,
          <div key="t" style={{ minWidth: 0 }}>
            <div style={{ fontWeight: 600, color: '#fff', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 220 }}>
              {r.titulo || 'Reporte sin título'}
            </div>
            <div style={{ fontSize: 11, color: 'rgba(255,255,255,0.4)', maxWidth: 220, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {r.descripcion}
            </div>
          </div>,
          <span key="z" style={{ color: 'rgba(255,255,255,0.6)' }}>{r.zona ?? 'Sin zona'}</span>,
          badgeEstado(r.estado),
          <span key="f" style={{ color: 'rgba(255,255,255,0.5)', fontSize: 11 }}>{formatoFecha(r.createdAt)}</span>,
          <select
            key="a"
            value={r.estado}
            onChange={(e) => cambiarEstado(r, e.target.value)}
            style={{
              background: 'rgba(255,255,255,0.06)',
              border: '1px solid rgba(255,255,255,0.15)',
              borderRadius: 8,
              padding: '5px 8px',
              color: '#fff',
              fontSize: 11,
              outline: 'none',
              cursor: 'pointer',
            }}
          >
            {ESTADOS.map((s) => <option key={s} value={s}>{s}</option>)}
          </select>,
        ]}
      />
    </AdminLayout>
  );
}