import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { reporteService } from '../../services/reporteService';
import type { ReporteModel } from '../../services/reporteService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import './dashboard.css';

/**
 * Dashboard del Ciudadano — espejo de HomeScreen (Flutter) para rol Ciudadano.
 * Muestra: saludo, KPI "Mis Reportes" (conectado al backend vía /api/mis-reportes),
 * accesos rápidos y navegación lateral.
 */

interface Modulo {
  icono: string;
  titulo: string;
  sub: string;
  color: string;
  ruta: string;
}

const MODULOS_CIUDADANO: Modulo[] = [
  {
    icono: '⚠️',
    titulo: 'Nuevo reporte',
    sub: 'Ciudadano',
    color: '#F59E0B',
    ruta: '/nuevo-reporte',
  },
  {
    icono: '📋',
    titulo: 'Mis reportes',
    sub: 'Seguimiento',
    color: '#10B981',
    ruta: '/mis-reportes',
  },
  {
    icono: '📅',
    titulo: 'Horarios',
    sub: 'Recolección',
    color: '#0EA5E9',
    ruta: '/horarios',
  },
  {
    icono: '👤',
    titulo: 'Perfil',
    sub: 'Personal',
    color: '#9333EA',
    ruta: '/perfil',
  },
];

function nombreCorto(nombre: string): string {
  return nombre.split(' ')[0] ?? 'Usuario';
}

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

function formatoTiempo(fechaStr: string): string {
  try {
    const fecha = new Date(fechaStr);
    const diff = Date.now() - fecha.getTime();
    const minutos = Math.floor(diff / 60000);
    if (minutos < 1) return 'Hace un momento';
    if (minutos < 60) return `Hace ${minutos} min`;
    const horas = Math.floor(minutos / 60);
    if (horas < 24) return `Hace ${horas} h`;
    const dias = Math.floor(horas / 24);
    if (dias < 7) return `Hace ${dias} d`;
    return `${fecha.getDate()}/${fecha.getMonth() + 1}/${fecha.getFullYear()}`;
  } catch {
    return '';
  }
}

export default function DashboardCiudadano() {
  const navigate = useNavigate();
  const { usuario, cerrarSesion } = useAuth();

  const [misReportes, setMisReportes] = useState<ReporteModel[]>([]);
  const [cargandoReportes, setCargandoReportes] = useState(true);
  const [errorReportes, setErrorReportes] = useState<string | null>(null);

  const cargarMisReportes = async () => {
    setCargandoReportes(true);
    const { reportes, error } = await reporteService.listarMisReportes();
    setMisReportes(reportes ?? []);
    setErrorReportes(error);
    setCargandoReportes(false);
  };

  useEffect(() => {
    cargarMisReportes();
  }, []);

  const ultimoReporte = misReportes.length > 0 ? misReportes[0] : null;
  const ultimoEstado = ultimoReporte?.estado ?? null;

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  return (
    <div className="dash-screen">
      <AnimatedBackground />
      <div className="dash-content">
        {/* ── Sidebar ────────────────────────────────────── */}
        <aside className="dash-sidebar">
          <div className="dash-sidebar-user">
            <div className="dash-avatar">
              {usuario?.avatarUrl ? (
                <img src={usuario.avatarUrl} alt="Avatar" />
              ) : (
                <span>{inicial}</span>
              )}
            </div>
            <div style={{ minWidth: 0 }}>
              <div className="dash-avatar-text">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="dash-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>

          <nav className="dash-sidebar-nav">
            <button className="dash-nav-item active" onClick={() => navigate('/home')}>
              <span>🏠</span> Inicio
            </button>
            <button
              className="dash-nav-item"
              onClick={() => navigate('/mis-reportes')}
            >
              <span>📋</span> Mis reportes
            </button>
            <button className="dash-nav-item" onClick={() => navigate('/nuevo-reporte')}>
              <span>⚠️</span> Nuevo reporte
            </button>
            <button className="dash-nav-item" onClick={() => navigate('/horarios')}>
              <span>📅</span> Horarios
            </button>
            <button className="dash-nav-item" onClick={() => navigate('/perfil')}>
              <span>👤</span> Mi Perfil
            </button>
          </nav>

          <div className="dash-sidebar-footer">
            <button className="dash-logout-btn" onClick={handleLogout}>
              <span>🚪</span> Cerrar sesión
            </button>
          </div>
        </aside>

        {/* ── Main ───────────────────────────────────────── */}
        <main className="dash-main">
          <div className="dash-topbar">
            <h1>Dashboard</h1>
            <div className="dash-topbar-actions">
              <button className="dash-icon-btn" onClick={cargarMisReportes} title="Actualizar">
                🔄
              </button>
            </div>
          </div>

          {/* Banner de bienvenida */}
          <div className="dash-banner">
            <div>
              <div className="dash-banner-label">DASHBOARD</div>
              <div className="dash-banner-title">¡Hola, {nombreCorto(usuario?.nombre ?? '')}! 👋</div>
              <div className="dash-banner-email">{usuario?.email ?? ''}</div>
            </div>
            <div className="dash-banner-icon">♻️</div>
          </div>

          {/* KPI Mis Reportes */}
          <div className="dash-kpi-grid">
            <div className="dash-kpi-card" onClick={() => navigate('/mis-reportes')}>
              <div className="dash-kpi-header">
                <span className="dash-kpi-icon">📋</span>
              </div>
              <div className="dash-kpi-value">
                {cargandoReportes ? '…' : misReportes.length}
              </div>
              <div className="dash-kpi-label">Mis Reportes</div>
              <span className="dash-kpi-badge">
                {errorReportes
                  ? 'Sin conexión'
                  : ultimoEstado
                  ? ultimoEstado
                  : misReportes.length > 0
                  ? 'activos'
                  : 'ninguno aún'}
              </span>
            </div>
          </div>

          {/* Accesos rápidos */}
          <h2 className="dash-modulos-title">Módulos del sistema</h2>
          <div className="dash-modulos-grid">
            {MODULOS_CIUDADANO.map((m) => (
              <div
                key={m.titulo}
                className="dash-modulo-card"
                onClick={() => navigate(m.ruta.replace('#', '/home?seccion='))}
              >
                <span
                  className="dash-modulo-icon"
                  style={{ background: `${m.color}26` }}
                >
                  {m.icono}
                </span>
                <span className="dash-modulo-title">{m.titulo}</span>
                <span className="dash-modulo-sub">{m.sub}</span>
              </div>
            ))}
          </div>

          {/* Actividad reciente */}
          <div className="dash-actividad">
            <div className="dash-actividad-header">
              <span className="dash-actividad-title">Actividad reciente</span>
            </div>

            {cargandoReportes ? (
              <div style={{ padding: '20px', textAlign: 'center', color: 'rgba(255,255,255,0.4)', fontSize: 12 }}>
                Cargando…
              </div>
            ) : errorReportes ? (
              <div style={{ padding: '20px', textAlign: 'center', color: '#EF4444', fontSize: 12 }}>
                No se pudieron cargar tus reportes.
              </div>
            ) : misReportes.length === 0 ? (
              <div style={{ padding: '20px', textAlign: 'center', color: 'rgba(255,255,255,0.4)', fontSize: 12 }}>
                Aún no has reportado incidencias.
              </div>
            ) : (
              misReportes.slice(0, 5).map((r) => {
                const c = colorEstado(r.estado);
                return (
                  <div key={r.id} className="dash-actividad-item">
                    <span
                      className="dash-actividad-icon"
                      style={{ background: `${c}1F` }}
                    >
                      ⚠️
                    </span>
                    <div className="dash-actividad-info">
                      <div className="dash-actividad-titulo">{r.titulo || 'Reporte sin título'}</div>
                      <div className="dash-actividad-sub" style={{ color: c }}>
                        {r.estado} · {formatoTiempo(r.createdAt)}
                      </div>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </main>
      </div>
    </div>
  );
}