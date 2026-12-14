import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import AnimatedBackground from './AnimatedBackground';
import '../../screens/dashboard/dashboard.css';

interface NavItem { icono: string; label: string; ruta: string }
interface SidebarLayoutProps {
  children: React.ReactNode;
  activo: string;
  items?: NavItem[];
  titulo?: string;
}

const ITEMS_DEFECTO: NavItem[] = [
  { icono: '🏠', label: 'Inicio', ruta: '/home' },
  { icono: '📋', label: 'Mis reportes', ruta: '/mis-reportes' },
  { icono: '⚠️', label: 'Nuevo reporte', ruta: '/nuevo-reporte' },
  { icono: '🔔', label: 'Notificaciones', ruta: '/notificaciones' },
  { icono: '📅', label: 'Horarios', ruta: '/horarios' },
  { icono: '👤', label: 'Mi Perfil', ruta: '/perfil' },
  { icono: '⚙️', label: 'Ajustes', ruta: '/ajustes' },
];

/** Layout con fondo animado + sidebar + contenido — reutilizado en todas las pantallas del Ciudadano */
export default function SidebarLayout({ children, activo, items = ITEMS_DEFECTO }: SidebarLayoutProps) {
  const nav = useNavigate();
  const { usuario, cerrarSesion } = useAuth();
  const ini = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  const logout = async () => { await cerrarSesion(); nav('/login'); };

  return (
    <div className="dash-screen">
      <AnimatedBackground />
      <div className="dash-content">
        <aside className="dash-sidebar">
          <div className="dash-sidebar-user">
            <div className="dash-avatar">
              {usuario?.avatarUrl ? <img src={usuario.avatarUrl} alt="" /> : <span>{ini}</span>}
            </div>
            <div style={{ minWidth: 0 }}>
              <div className="dash-avatar-text">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="dash-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>
          <nav className="dash-sidebar-nav">
            {items.map((n) => (
              <button key={n.ruta} className={`dash-nav-item ${activo === n.ruta ? 'active' : ''}`} onClick={() => nav(n.ruta)}>
                <span>{n.icono}</span> {n.label}
              </button>
            ))}
          </nav>
          <div className="dash-sidebar-footer">
            <button className="dash-logout-btn" onClick={logout}><span>🚪</span> Cerrar sesión</button>
          </div>
        </aside>
        <main className="dash-main">{children}</main>
      </div>
    </div>
  );
}