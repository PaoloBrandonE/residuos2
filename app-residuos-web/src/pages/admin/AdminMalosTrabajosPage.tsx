import { useCallback, useEffect, useState } from 'react';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import { apiGet, apiPatch } from '../../services/apiClient';

/**
 * Rediseño completo de Malos Trabajos.
 * Cards modernas con fotografía, descripción completa, datos del reporte y acciones.
 * Consume: GET /api/reportes (admin) y PATCH /api/reportes/:id/estado.
 */

interface ReporteAdmin {
  idReporte: number;
  titulo: string;
  descripcion: string;
  fotoUrl: string | null;
  estado: string;
  zona: string | null;
  tipo: string | null;
  ciudadano: string | null;
  createdAt: string;
  latitud: number;
  longitud: number;
}

const ESTADOS = ['Pendiente', 'En Proceso', 'Resuelto', 'Rechazado'];

function colorEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso': return '#0EA5E9';
    case 'Resuelto': return '#10B981';
    case 'Rechazado': return '#EF4444';
    default: return '#F59E0B';
  }
}

function formatoFecha(iso: string): string {
  try {
    const d = new Date(iso);
    return d.toLocaleDateString('es-PE', { day: '2-digit', month: '2-digit', year: 'numeric' })
      + ' ' + d.toLocaleTimeString('es-PE', { hour: '2-digit', minute: '2-digit' });
  } catch { return iso; }
}

export default function AdminMalosTrabajosPage() {
  const [items, setItems] = useState<ReporteAdmin[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [filtroEstado, setFiltroEstado] = useState('Todos');
  const [busqueda, setBusqueda] = useState('');
  const [cambiandoIds, setCambiandoIds] = useState<Set<number>>(new Set());

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    try {
      const response = await apiGet<{ reportes?: any[] }>('/api/reportes', { requireAuth: true });
      if (response.success && response.data?.reportes) {
        setItems(response.data.reportes.map((r: any) => ({
          idReporte: r.idReporte,
          titulo: r.titulo ?? 'Sin título',
          descripcion: r.descripcion ?? '',
          fotoUrl: r.fotoUrl ?? null,
          estado: r.estado ?? 'Pendiente',
          zona: r.zona ?? null,
          tipo: r.tipo ?? null,
          ciudadano: r.ciudadano ?? null,
          createdAt: r.createdAt ?? new Date().toISOString(),
          latitud: r.latitud ?? 0,
          longitud: r.longitud ?? 0,
        })));
      } else {
        setError(response.error ?? 'No se pudieron cargar los reportes');
      }
    } catch (e) {
      setError(`Error al cargar: ${e}`);
    } finally {
      setCargando(false);
    }
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const cambiarEstado = async (item: ReporteAdmin, nuevo: string) => {
    setCambiandoIds((prev) => new Set(prev).add(item.idReporte));
    const response = await apiPatch(
      `/api/reportes/${item.idReporte}/estado`,
      { estado: nuevo },
      { requireAuth: true }
    );
    setCambiandoIds((prev) => {
      const next = new Set(prev);
      next.delete(item.idReporte);
      return next;
    });
    if (response.success) {
      cargar();
    } else {
      alert(`Error: ${response.error ?? 'No se pudo actualizar'}`);
    }
  };

  const q = busqueda.toLowerCase();
  const datosFiltrados = items.filter((i) => {
    if (filtroEstado !== 'Todos' && i.estado !== filtroEstado) return false;
    if (q && !i.titulo.toLowerCase().includes(q) && !i.descripcion.toLowerCase().includes(q) && !(i.zona ?? '').toLowerCase().includes(q)) return false;
    return true;
  });

  return (
    <AdminLayout activo="/admin/malos-trabajos">
      <AdminHeader titulo="Malos Trabajos" cargando={cargando} onRefrescar={cargar} />

      {/* Filtros */}
      <div className="mt-filtros">
        <input
          className="mt-search"
          placeholder="🔍 Buscar por título, descripción o zona…"
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
        <select className="mt-select" value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
          <option value="Todos">Todos los estados</option>
          {ESTADOS.map((s) => <option key={s} value={s}>{s}</option>)}
        </select>
      </div>

      {/* Estado: cargando */}
      {cargando && (
        <div className="mt-empty">
          <div className="mt-spinner" />
          <p>Cargando reportes…</p>
        </div>
      )}

      {/* Estado: error */}
      {!cargando && error && (
        <div className="mt-empty">
          <p style={{ color: '#EF4444' }}>⚠️ {error}</p>
          <button className="mt-btn-refresh" onClick={cargar}>Reintentar</button>
        </div>
      )}

      {/* Estado: vacío */}
      {!cargando && !error && datosFiltrados.length === 0 && (
        <div className="mt-empty">
          <p>No se encontraron reportes{busqueda ? ' con esos filtros' : ''}.</p>
        </div>
      )}

      {/* Grid de cards */}
      {!cargando && !error && datosFiltrados.length > 0 && (
        <div className="mt-grid">
          {datosFiltrados.map((r) => (
            <div key={r.idReporte} className="mt-card">
              {/* Foto */}
              <div className="mt-card-foto">
                {r.fotoUrl ? (
                  <img src={r.fotoUrl} alt={r.titulo} />
                ) : (
                  <div className="mt-card-foto-fallback">📷 Sin imagen</div>
                )}
              </div>

              {/* Contenido */}
              <div className="mt-card-body">
                <div className="mt-card-header-row">
                  <h3 className="mt-card-title">{r.titulo}</h3>
                  <span className="mt-badge-estado" style={{ background: colorEstado(r.estado) + '22', color: colorEstado(r.estado), borderColor: colorEstado(r.estado) + '44' }}>
                    {r.estado}
                  </span>
                </div>
                <p className="mt-card-desc">{r.descripcion}</p>

                <div className="mt-card-meta">
                  {r.zona && <span className="mt-meta-tag">📍 {r.zona}</span>}
                  {r.tipo && <span className="mt-meta-tag">🏷️ {r.tipo}</span>}
                  {r.ciudadano && <span className="mt-meta-tag">👤 {r.ciudadano}</span>}
                  <span className="mt-meta-tag">🕐 {formatoFecha(r.createdAt)}</span>
                </div>
              </div>

              {/* Acción: cambiar estado */}
              <div className="mt-card-footer">
                <select
                  className="mt-card-select"
                  value={r.estado}
                  disabled={cambiandoIds.has(r.idReporte)}
                  onChange={(e) => cambiarEstado(r, e.target.value)}
                >
                  {ESTADOS.map((s) => <option key={s} value={s}>{s}</option>)}
                </select>
                {cambiandoIds.has(r.idReporte) && <span className="mt-card-updating">⏳ Actualizando…</span>}
              </div>
            </div>
          ))}
        </div>
      )}
    </AdminLayout>
  );
}