import { useCallback, useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { reporteService } from '../../services/reporteService';
import type { ReporteModel } from '../../services/reporteService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import './mis_reportes.css';

/**
 * Módulo Mis Reportes del Ciudadano.
 * Consume GET /api/mis-reportes (con filtro ?estado=).
 * Incluye: listado, búsqueda, filtro por estado, orden, refresh,
 * estados vacíos, loading, errores y navegación al detalle.
 */

const ESTADOS_FILTRO = ['Todos', 'Pendiente', 'En Proceso', 'Resuelto', 'Rechazado'];
const ORDENES = ['Más Recientes', 'Más Antiguos'];

function colorEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso':
      return '#0EA5E9';
    case 'Resuelto':
      return '#10B981';
    case 'Rechazado':
      return '#EF4444';
    default:
      return '#F59E0B';
  }
}

function bgEstado(estado: string): string {
  switch (estado) {
    case 'En Proceso':
      return 'rgba(14, 165, 233, 0.15)';
    case 'Resuelto':
      return 'rgba(16, 185, 129, 0.15)';
    case 'Rechazado':
      return 'rgba(239, 68, 68, 0.15)';
    default:
      return 'rgba(245, 158, 11, 0.15)';
  }
}

function formatoFecha(fechaStr: string): string {
  try {
    const f = new Date(fechaStr);
    if (Number.isNaN(f.getTime())) return '—';
    return f.toLocaleDateString('es-PE', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
    });
  } catch {
    return '—';
  }
}

export default function MisReportes() {
  const navigate = useNavigate();
  const { usuario, cerrarSesion } = useAuth();

  const [reportes, setReportes] = useState<ReporteModel[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busqueda, setBusqueda] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('Todos');
  const [orden, setOrden] = useState('Más Recientes');
  // Paginación client-side (10 por página)
  const [pagina, setPagina] = useState(1);
  const POR_PAGINA = 10;
  const cargandoRef = useRef(false);

  const cargarReportes = useCallback(async () => {
    if (cargandoRef.current) return;
    cargandoRef.current = true;
    setCargando(true);
    setError(null);
    const { reportes, error } = await reporteService.listarMisReportes({
      estado: filtroEstado,
    });
    cargandoRef.current = false;
    setCargando(false);
    if (error) {
      setError(error);
    } else {
      setReportes(reportes ?? []);
      setPagina(1);
    }
  }, [filtroEstado]);

  useEffect(() => {
    cargarReportes();
  }, [cargarReportes]);

  // ── Filtros en memoria (búsqueda + orden) ─────────────────
  const reportesFiltrados = reportes
    .filter((r) => {
      if (!busqueda.trim()) return true;
      const q = busqueda.toLowerCase();
      return (
        r.titulo.toLowerCase().includes(q) ||
        r.descripcion.toLowerCase().includes(q) ||
        (r.zona ?? '').toLowerCase().includes(q)
      );
    })
    .sort((a, b) => {
      const da = new Date(a.createdAt).getTime();
      const db = new Date(b.createdAt).getTime();
      return orden === 'Más Antiguos' ? da - db : db - da;
    });

  const totalPaginas = Math.max(1, Math.ceil(reportesFiltrados.length / POR_PAGINA));
  const reportesPaginados = reportesFiltrados.slice(
    (pagina - 1) * POR_PAGINA,
    pagina * POR_PAGINA
  );

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  const renderEstado = () => {
    if (cargando) {
      return (
        <div className="mr-estado">
          <div className="mr-loading-spinner" />
          <div className="mr-estado-titulo">Cargando tus reportes…</div>
        </div>
      );
    }
    if (error) {
      return (
        <div className="mr-estado">
          <div className="mr-estado-icon">⚠️</div>
          <div className="mr-estado-titulo">No se pudieron cargar los reportes</div>
          <div className="mr-estado-sub">{error}</div>
          <button className="mr-reintentar-btn" onClick={cargarReportes}>
            Reintentar
          </button>
        </div>
      );
    }
    if (reportesFiltrados.length === 0) {
      return (
        <div className="mr-estado">
          <div className="mr-estado-icon">📋</div>
          <div className="mr-estado-titulo">
            {busqueda.trim() || filtroEstado !== 'Todos'
              ? 'No hay resultados con los filtros actuales'
              : 'No has creado reportes aún'}
          </div>
          <div className="mr-estado-sub">
            {busqueda.trim() || filtroEstado !== 'Todos'
              ? 'Prueba con otros filtros o limpia la búsqueda.'
              : 'Toca "Nuevo reporte" para reportar un problema.'}
          </div>
        </div>
      );
    }
  };

  return (
    <div className="mr-screen">
      <AnimatedBackground />
      <div className="mr-content">
        {/* ── Sidebar ─────────────────────────────────── */}
        <aside className="mr-sidebar">
          <div className="mr-sidebar-user">
            <div className="mr-avatar">
              {usuario?.avatarUrl ? (
                <img src={usuario.avatarUrl} alt="Avatar" />
              ) : (
                <span>{inicial}</span>
              )}
            </div>
            <div style={{ minWidth: 0 }}>
              <div className="mr-avatar-text">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="mr-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>

          <nav className="mr-sidebar-nav">
            <button className="mr-nav-item" onClick={() => navigate('/home')}>
              <span>🏠</span> Inicio
            </button>
            <button className="mr-nav-item active">
              <span>📋</span> Mis reportes
            </button>
            <button className="mr-nav-item" onClick={() => navigate('/nuevo-reporte')}>
              <span>⚠️</span> Nuevo reporte
            </button>
            <button className="mr-nav-item" onClick={() => navigate('/perfil')}>
              <span>👤</span> Mi Perfil
            </button>
          </nav>

          <div className="mr-sidebar-footer">
            <button className="mr-logout-btn" onClick={handleLogout}>
              <span>🚪</span> Cerrar sesión
            </button>
          </div>
        </aside>

        {/* ── Main ────────────────────────────────────── */}
        <main className="mr-main">
          <div className="mr-topbar">
            <h1>Mis Reportes</h1>
            <div className="mr-topbar-actions">
              <button className="mr-refresh-btn" onClick={cargarReportes} title="Actualizar">
                🔄
              </button>
            </div>
          </div>

          {/* Controles: búsqueda + filtro + orden */}
          <div className="mr-controls">
            <input
              className="mr-busqueda"
              placeholder="🔍 Buscar por título, descripción o distrito…"
              value={busqueda}
              onChange={(e) => {
                setBusqueda(e.target.value);
                setPagina(1);
              }}
            />
            <select
              className="mr-select"
              value={filtroEstado}
              onChange={(e) => setFiltroEstado(e.target.value)}
            >
              {ESTADOS_FILTRO.map((e) => (
                <option key={e} value={e}>
                  {e === 'Todos' ? 'Todos los estados' : e}
                </option>
              ))}
            </select>
            <select
              className="mr-select"
              value={orden}
              onChange={(e) => setOrden(e.target.value)}
            >
              {ORDENES.map((o) => (
                <option key={o} value={o}>
                  {o}
                </option>
              ))}
            </select>
          </div>

          {/* Estados */}
          {!cargando && !error ? (
            reportesFiltrados.length === 0 ? (
              renderEstado()
            ) : (
              <>
                <div className="mr-lista">
                  {reportesPaginados.map((r) => {
                    const c = colorEstado(r.estado);
                    return (
                      <div
                        key={r.id}
                        className="mr-card"
                        onClick={() => navigate(`/mis-reportes/${r.id}`)}
                      >
                        <div className="mr-card-foto">
                          {r.fotoUrl ? (
                            <img src={r.fotoUrl} alt={r.titulo || 'Reporte'} />
                          ) : (
                            <span>⚠️</span>
                          )}
                        </div>
                        <div className="mr-card-info">
                          <div className="mr-card-titulo">{r.titulo || 'Reporte sin título'}</div>
                          <div className="mr-card-meta">
                            <span>📅 {formatoFecha(r.createdAt)}</span>
                            {r.zona && <span>📍 {r.zona}</span>}
                          </div>
                          <div className="mr-card-ubicacion">
                            📍 {r.latitud.toFixed(4)}, {r.longitud.toFixed(4)}
                          </div>
                        </div>
                        <span
                          className="mr-badge"
                          style={{ color: c, background: bgEstado(r.estado) }}
                        >
                          {r.estado}
                        </span>
                      </div>
                    );
                  })}
                </div>

                {/* Paginación */}
                {totalPaginas > 1 && (
                  <div
                    style={{
                      display: 'flex',
                      gap: 8,
                      justifyContent: 'center',
                      marginTop: 16,
                    }}
                  >
                    <button
                      className="mr-reintentar-btn"
                      disabled={pagina <= 1}
                      onClick={() => setPagina((p) => Math.max(1, p - 1))}
                    >
                      ← Anterior
                    </button>
                    <span
                      style={{
                        alignSelf: 'center',
                        fontSize: 12,
                        color: 'rgba(255,255,255,0.5)',
                      }}
                    >
                      {pagina} / {totalPaginas}
                    </span>
                    <button
                      className="mr-reintentar-btn"
                      disabled={pagina >= totalPaginas}
                      onClick={() => setPagina((p) => Math.min(totalPaginas, p + 1))}
                    >
                      Siguiente →
                    </button>
                  </div>
                )}
              </>
            )
          ) : (
            renderEstado()
          )}
        </main>
      </div>
    </div>
  );
}