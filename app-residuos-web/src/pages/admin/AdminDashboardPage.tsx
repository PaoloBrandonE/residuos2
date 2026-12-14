import { useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { useResumenMunicipal } from '../../hooks/useResumenMunicipal';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import KPICard from '../../components/root/KPICard';
import UpdateIndicator from '../../components/root/UpdateIndicator';
import '../../screens/dashboard/dashboard.css';

/**
 * Dashboard del Rol Administrador Municipal — espejo de AdminMunicipalScreen (Flutter).
 *
 * Compuesto por componentes reutilizables:
 *   - useResumenMunicipal → carga/error/refresh del resumen municipal
 *   - AdminLayout          → layout con sidebar del Administrador
 *   - AdminHeader          → header con badge ADMIN
 *   - KPICard              → tarjetas de indicadores
 *   - UpdateIndicator      → indicador de última actualización
 *
 * KPIs reales del backend (vía monitoreoService.obtenerResumen):
 *   - GET /api/estadisticas/usuarios
 *   - GET /api/estadisticas/rutas
 *   - GET /api/estadisticas/residuos?desde=&hasta=
 *   - GET /api/estadisticas/alertas
 *   - GET /api/unidades
 *   - GET /api/recolectores
 */

interface Modulo {
  icono: string;
  titulo: string;
  sub: string;
  color: string;
  ruta: string;
}

const MODULOS_ADMIN: Modulo[] = [
  { icono: '⚠️', titulo: 'Malos trabajos', sub: 'Incidencias de recolección', color: '#EF4444', ruta: '/admin/malos-trabajos' },
  { icono: '🚛', titulo: 'Monitoreo', sub: 'Ubicación de unidades', color: '#6B21A8', ruta: '/admin/monitoreo' },
  { icono: '🗺️', titulo: 'Seguimiento', sub: 'Historial de rutas y eventos', color: '#F59E0B', ruta: '/admin/seguimiento' },
  { icono: '📈', titulo: 'Estadísticas', sub: 'Usuarios, rutas, residuos, alertas', color: '#9333EA', ruta: '/admin/estadisticas' },
  { icono: '🚚', titulo: 'Gestión Unidades', sub: 'Flota de vehículos', color: '#F97316', ruta: '/admin/unidades' },
  { icono: '📅', titulo: 'Horarios', sub: 'Horarios de recolección', color: '#4ADE80', ruta: '/admin/horarios' },
];

function nombreCorto(nombre: string): string {
  return nombre.split(' ')[0] ?? 'Usuario';
}

export default function AdminDashboardPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const { usuario } = useAuth();
  const { resumen, cargando, error, ultimaActualizacion, refrescar } = useResumenMunicipal(true, 60000);

  const rutaActiva = location.pathname;

  return (
    <AdminLayout activo={rutaActiva}>
      <AdminHeader
        titulo="Panel Municipal"
        ultimaActualizacion={ultimaActualizacion ? `Datos actualizados · ${ultimaActualizacion}` : ''}
        cargando={cargando}
        onRefrescar={refrescar}
      />

      <div className="dash-banner" style={{ background: 'linear-gradient(135deg, #0369A1, #1E1B4B)', borderColor: 'rgba(14,165,233,0.35)', boxShadow: '0 8px 20px rgba(14,165,233,0.3)' }}>
        <div>
          <div className="dash-banner-label">MUNICIPALIDAD</div>
          <div className="dash-banner-title">¡Hola, {nombreCorto(usuario?.nombre ?? '')}! 🏛️</div>
          <div className="dash-banner-email">{usuario?.email ?? ''}</div>
        </div>
        <div className="dash-banner-icon">🏛️</div>
      </div>

      {error && (
        <div className="dash-error-banner">
          ⚠️ {error}
        </div>
      )}

      <UpdateIndicator
        cargando={cargando}
        ultimaActualizacion={ultimaActualizacion}
        onActualizar={refrescar}
        colorAccion="#0EA5E9"
      />

      <div className="dash-kpi-grid">
        <KPICard icono="👥" titulo="Usuarios" valor={resumen.totalUsuarios} badge="municipio" color="#9333EA" cargando={cargando} error={error != null} onClic={() => navigate('/admin/estadisticas')} />
        <KPICard icono="🚛" titulo="Recolectores" valor={resumen.totalRecolectores} badge="rol" color="#6B21A8" cargando={cargando} error={error != null} onClic={() => navigate('/admin/monitoreo')} />
        <KPICard icono="🛣️" titulo="Rutas activas" valor={resumen.rutasActivas} badge="operación" color="#10B981" cargando={cargando} error={error != null} onClic={() => navigate('/admin/estadisticas')} />
        <KPICard icono="⏳" titulo="Reportes pendientes" valor={resumen.reportesPendientes} badge="ciudadanos" color="#F59E0B" cargando={cargando} error={error != null} onClic={() => navigate('/admin/estadisticas')} />
        <KPICard icono="🚨" titulo="Alertas hoy" valor={resumen.alertasHoy} badge="notificaciones" color="#EF4444" cargando={cargando} error={error != null} onClic={() => navigate('/admin/estadisticas')} />
        <KPICard icono="♻️" titulo="Residuos (mes)" valor={`${resumen.residuosMesTon.toFixed(1)} t`} badge="kg registrados" color="#4ADE80" cargando={cargando} error={error != null} onClic={() => navigate('/admin/estadisticas')} />
        <KPICard icono="📡" titulo="Recolectores en línea" valor={`${resumen.recolectoresEnLinea}/${resumen.totalRecolectoresMonitoreo}`} badge="tiempo real" color="#6B21A8" cargando={cargando} error={error != null} onClic={() => navigate('/admin/monitoreo')} />
      </div>

      <h2 className="dash-modulos-title">Gestión y operación</h2>
      <div className="dash-modulos-grid">
        {MODULOS_ADMIN.map((m) => (
          <div key={m.titulo} className="dash-modulo-card" onClick={() => navigate(m.ruta)}>
            <span className="dash-modulo-icon" style={{ background: `${m.color}26` }}>
              {m.icono}
            </span>
            <span className="dash-modulo-title">{m.titulo}</span>
            <span className="dash-modulo-sub">{m.sub}</span>
          </div>
        ))}
      </div>
    </AdminLayout>
  );
}