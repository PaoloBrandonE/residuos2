import { useCallback, useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { horarioService } from '../../services/horarioService';
import type { RutaDetalle } from '../../services/horarioService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import './horarios.css';

function formatHora(h: string): string {
  if (!h) return '—';
  const [hh, mm] = h.split(':');
  return `${hh}:${mm ?? '00'}`;
}

export default function Horarios() {
  const navigate = useNavigate();
  const { usuario, cerrarSesion } = useAuth();
  const [rutas, setRutas] = useState<RutaDetalle[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busqueda, setBusqueda] = useState('');
  const [filtroDistrito, setFiltroDistrito] = useState('Todos');

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const { rutas: lista, error } = await horarioService.listarRutas();
    if (error || !lista) {
      setError(error ?? 'No se pudieron cargar las rutas');
      setCargando(false);
      return;
    }
    // Obtener horarios de cada ruta
    const detalles = await Promise.all(
      lista.map(async (r) => {
        const { ruta } = await horarioService.obtenerRutaConHorarios(r.idRuta);
        return ruta;
      })
    );
    setRutas(detalles.filter((r): r is RutaDetalle => r != null));
    setCargando(false);
  }, []);

  useEffect(() => {
    cargar();
  }, [cargar]);

  const distritos = Array.from(
    new Set(rutas.map((r) => r.zona?.nombre ?? 'Sin distrito'))
  );

  const filtradas = rutas.filter((r) => {
    const distrito = r.zona?.nombre ?? 'Sin distrito';
    if (filtroDistrito !== 'Todos' && distrito !== filtroDistrito) return false;
    if (!busqueda.trim()) return true;
    const q = busqueda.toLowerCase();
    return r.nombre.toLowerCase().includes(q) || distrito.toLowerCase().includes(q);
  });

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  return (
    <div className="hr-screen">
      <AnimatedBackground />
      <div className="hr-content">
        <aside className="hr-sidebar">
          <div className="hr-sidebar-user">
            <div className="hr-avatar">
              {usuario?.avatarUrl ? <img src={usuario.avatarUrl} alt="Avatar" /> : <span>{inicial}</span>}
            </div>
            <div style={{ minWidth: 0 }}>
              <div className="hr-avatar-text">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="hr-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>
          <nav className="hr-sidebar-nav">
            <button className="hr-nav-item" onClick={() => navigate('/home')}><span>🏠</span> Inicio</button>
            <button className="hr-nav-item" onClick={() => navigate('/mis-reportes')}><span>📋</span> Mis reportes</button>
            <button className="hr-nav-item" onClick={() => navigate('/nuevo-reporte')}><span>⚠️</span> Nuevo reporte</button>
            <button className="hr-nav-item active"><span>📅</span> Horarios</button>
            <button className="hr-nav-item" onClick={() => navigate('/perfil')}><span>👤</span> Mi Perfil</button>
          </nav>
          <div className="hr-sidebar-footer">
            <button className="hr-logout-btn" onClick={handleLogout}><span>🚪</span> Cerrar sesión</button>
          </div>
        </aside>

        <main className="hr-main">
          <div className="hr-topbar">
            <h1>Horarios de Recolección</h1>
            <button className="hr-refresh-btn" onClick={cargar} title="Actualizar">🔄</button>
          </div>

          <div className="hr-controls">
            <input
              className="hr-busqueda"
              placeholder="🔍 Buscar por ruta o distrito…"
              value={busqueda}
              onChange={(e) => setBusqueda(e.target.value)}
            />
            <select
              className="hr-select"
              value={filtroDistrito}
              onChange={(e) => setFiltroDistrito(e.target.value)}
            >
              <option value="Todos">Todos los distritos</option>
              {distritos.map((d) => (
                <option key={d} value={d}>{d}</option>
              ))}
            </select>
          </div>

          {cargando ? (
            <div className="hr-estado">
              <div className="hr-loading-spinner" />
              <div className="hr-estado-titulo">Cargando horarios…</div>
            </div>
          ) : error ? (
            <div className="hr-estado">
              <div className="hr-estado-icon">⚠️</div>
              <div className="hr-estado-titulo">No se pudieron cargar los horarios</div>
              <div className="hr-estado-sub">{error}</div>
              <button className="hr-reintentar-btn" onClick={cargar}>Reintentar</button>
            </div>
          ) : filtradas.length === 0 ? (
            <div className="hr-estado">
              <div className="hr-estado-icon">📅</div>
              <div className="hr-estado-titulo">
                {busqueda.trim() || filtroDistrito !== 'Todos'
                  ? 'No hay horarios con los filtros actuales'
                  : 'No hay horarios de recolección registrados'}
              </div>
              <div className="hr-estado-sub">
                {busqueda.trim() || filtroDistrito !== 'Todos'
                  ? 'Prueba con otros filtros.'
                  : 'Consulta nuevamente más tarde.'}
              </div>
            </div>
          ) : (
            <div className="hr-lista">
              {filtradas.map((r) => (
                <div key={r.idRuta} className="hr-card">
                  <div className="hr-card-header">
                    <span className="hr-card-titulo">🚛 {r.nombre}</span>
                    {r.estado ? (
                      <span style={{ fontSize: 10, color: '#10B981', fontWeight: 600 }}>● Activa</span>
                    ) : (
                      <span style={{ fontSize: 10, color: '#F59E0B', fontWeight: 600 }}>● Inactiva</span>
                    )}
                  </div>
                  <div className="hr-card-distrito">📍 {r.zona?.nombre ?? 'Sin distrito'}</div>
                  <div className="hr-horarios">
                    {r.horarios.length === 0 ? (
                      <span className="hr-sin-horarios">Sin horarios registrados</span>
                    ) : (
                      r.horarios.map((h) => (
                        <div key={h.idHorario} className="hr-horario-fila">
                          <span className="hr-dia">{h.diaSemana}</span>
                          <span className="hr-hora">🕐 {formatHora(h.horaInicio)} - {formatHora(h.horaFin)}</span>
                        </div>
                      ))
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}
        </main>
      </div>
    </div>
  );
}