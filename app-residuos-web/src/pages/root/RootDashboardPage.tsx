import { useLocation, useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { useRootStats } from '../../hooks/useRootStats';
import LogsCard from '../../components/root/LogsCard';
import RootHeader from '../../components/root/RootHeader';
import RootStats from '../../components/root/RootStats';
import UpdateIndicator from '../../components/root/UpdateIndicator';
import RootLayout from '../../layouts/RootLayout';
import '../../screens/dashboard/dashboard.css';

interface Modulo {
  icono: string;
  titulo: string;
  sub: string;
  color: string;
  ruta: string;
}

const MODULOS_ROOT: Modulo[] = [
  { icono: '🛡️', titulo: 'Panel Root', sub: 'Resumen completo', color: '#DC2626', ruta: '/root' },
  { icono: '🏛️', titulo: 'Municipalidades', sub: 'Gestión global', color: '#0EA5E9', ruta: '/root/municipalidades' },
  { icono: '👥', titulo: 'Administradores', sub: 'Gestión de cuentas', color: '#7C3AED', ruta: '/root/administradores' },
  { icono: '👥', titulo: 'Usuarios', sub: 'Gestor global', color: '#9333EA', ruta: '/root/usuarios' },
  { icono: '👤', titulo: 'Mi Perfil', sub: 'Editar perfil y contraseña', color: '#10B981', ruta: '/root/perfil' },
];

function nombreCorto(nombre: string): string {
  return nombre.split(' ')[0] ?? 'Usuario';
}

export default function RootDashboardPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const { usuario } = useAuth();
  const { resumen, cargando, error, ultimaActualizacion, refrescar } = useRootStats();

  return (
    <RootLayout activo={location.pathname}>
      <RootHeader
        titulo="Panel Root"
        ultimaActualizacion={ultimaActualizacion ? `Datos actualizados · ${ultimaActualizacion}` : ''}
        cargando={cargando}
        onRefrescar={refrescar}
      />

      <div className="dash-banner">
        <div>
          <div className="dash-banner-label">Dashboard</div>
          <div className="dash-banner-title">¡Hola, {nombreCorto(usuario?.nombre ?? '')}! 👋</div>
          <div className="dash-banner-email">{usuario?.email ?? ''}</div>
        </div>
        <div className="dash-banner-icon">🛡️</div>
      </div>

      {error && <div className="dash-error-banner">⚠️ {error}</div>}

      <UpdateIndicator
        cargando={cargando}
        ultimaActualizacion={ultimaActualizacion}
        onActualizar={refrescar}
      />

      <RootStats
        resumen={resumen}
        cargando={cargando}
        error={error}
        onClickRutas={() => navigate('/root')}
      />

      <h2 className="dash-modulos-title">Módulos del sistema</h2>
      <div className="dash-modulos-grid">
        {MODULOS_ROOT.map((modulo) => (
          <button
            key={modulo.ruta}
            type="button"
            className="dash-modulo-card"
            onClick={() => navigate(modulo.ruta)}
          >
            <span className="dash-modulo-icon" style={{ background: `${modulo.color}26` }}>
              {modulo.icono}
            </span>
            <span className="dash-modulo-title">{modulo.titulo}</span>
            <span className="dash-modulo-sub">{modulo.sub}</span>
          </button>
        ))}
      </div>

      <LogsCard error={error != null} />
    </RootLayout>
  );
}
