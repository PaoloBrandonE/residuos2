import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { reporteService } from '../../services/reporteService';
import type { ReporteModel } from '../../services/reporteService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import './mis_reportes.css';

/**
 * Detalle de un Reporte del Ciudadano.
 * Consume GET /api/mis-reportes/:id (autenticado).
 * Si el reporte no pertenece al usuario, el backend responde 403.
 */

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

export default function DetalleReporte() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { usuario, cerrarSesion } = useAuth();

  const [reporte, setReporte] = useState<ReporteModel | null>(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!id) return;
    reporteService.obtenerMisReporte(Number(id)).then(({ reporte, error }) => {
      setCargando(false);
      if (error) setError(error);
      else setReporte(reporte);
    });
  }, [id]);

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  return (
    <div className="mr-screen">
      <AnimatedBackground />
      <div className="mr-content">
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
            <button className="mr-nav-item" onClick={() => navigate('/mis-reportes')}>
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

        <main className="mr-main">
          <div className="mr-topbar">
            <h1>Detalle del Reporte</h1>
            <button className="mr-refresh-btn" onClick={() => navigate('/mis-reportes')}>
              ← Volver
            </button>
          </div>

          {cargando ? (
            <div className="mr-estado">
              <div className="mr-loading-spinner" />
              <div className="mr-estado-titulo">Cargando reporte…</div>
            </div>
          ) : error ? (
            <div className="mr-estado">
              <div className="mr-estado-icon">⚠️</div>
              <div className="mr-estado-titulo">No se pudo cargar el reporte</div>
              <div className="mr-estado-sub">{error}</div>
              <button className="mr-reintentar-btn" onClick={() => navigate('/mis-reportes')}>
                Volver a mis reportes
              </button>
            </div>
          ) : reporte ? (
            <div
              style={{
                maxWidth: 640,
                margin: '0 auto',
                background: 'rgba(255,255,255,0.05)',
                borderRadius: 20,
                border: '1px solid rgba(255,255,255,0.1)',
                overflow: 'hidden',
              }}
            >
              {/* Imagen */}
              <div
                style={{
                  width: '100%',
                  height: 240,
                  background: 'rgba(255,255,255,0.06)',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  fontSize: 48,
                }}
              >
                {reporte.fotoUrl ? (
                  <img
                    src={reporte.fotoUrl}
                    alt={reporte.titulo || 'Reporte'}
                    style={{ width: '100%', height: '100%', objectFit: 'cover' }}
                  />
                ) : (
                  <span>⚠️</span>
                )}
              </div>

              <div style={{ padding: 24 }}>
                <div
                  style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'flex-start',
                    marginBottom: 12,
                  }}
                >
                  <h2 style={{ fontSize: 18, fontWeight: 800, margin: 0, color: '#fff' }}>
                    {reporte.titulo || 'Reporte sin título'}
                  </h2>
                  <span
                    className="mr-badge"
                    style={{ color: colorEstado(reporte.estado), background: bgEstado(reporte.estado) }}
                  >
                    {reporte.estado}
                  </span>
                </div>

                <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginBottom: 16 }}>
                  📅 {formatoFecha(reporte.createdAt)}
                  {reporte.zona && ` · 📍 ${reporte.zona}`}
                </div>

                <p
                  style={{
                    fontSize: 13,
                    color: 'rgba(255,255,255,0.75)',
                    lineHeight: 1.6,
                    marginBottom: 20,
                  }}
                >
                  {reporte.descripcion || 'Sin descripción.'}
                </p>

                <div
                  style={{
                    padding: 12,
                    background: 'rgba(255,255,255,0.04)',
                    borderRadius: 12,
                    border: '1px solid rgba(255,255,255,0.08)',
                    fontSize: 12,
                    color: 'rgba(255,255,255,0.6)',
                  }}
                >
                  <div style={{ marginBottom: 4 }}>📍 Ubicación</div>
                  <div style={{ fontFamily: 'monospace', color: 'rgba(255,255,255,0.8)' }}>
                    Latitud: {reporte.latitud.toFixed(6)}
                    <br />
                    Longitud: {reporte.longitud.toFixed(6)}
                  </div>
                </div>
              </div>
            </div>
          ) : null}
        </main>
      </div>
    </div>
  );
}