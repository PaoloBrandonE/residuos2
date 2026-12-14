import SidebarLayout from '../components/common/SidebarLayout';

/**
 * Layout del Rol Administrador Municipal — construido sobre el mismo
 * SidebarLayout reutilizado en el Ciudadano y el Root.
 *
 * Define los 10 ítems de navegación exclusivos del Administrador Municipal:
 *   Dashboard, Monitoreo, Seguimiento, Estadísticas,
 *   Gestión Unidades, Horarios, Malos Trabajos,
 *   Mi Perfil, Notificaciones, Ajustes.
 *
 * Espejo de la estructura de navegación de AdminWebShell (Flutter).
 */
interface NavItem {
  icono: string;
  label: string;
  ruta: string;
}

const ITEMS_ADMIN: NavItem[] = [
  { icono: '🏛️', label: 'Dashboard', ruta: '/admin' },
  { icono: '🚛', label: 'Monitoreo', ruta: '/admin/monitoreo' },
  { icono: '🗺️', label: 'Seguimiento', ruta: '/admin/seguimiento' },
  { icono: '📈', label: 'Estadísticas', ruta: '/admin/estadisticas' },
  { icono: '🚚', label: 'Gestión Unidades', ruta: '/admin/unidades' },
  { icono: '📅', label: 'Horarios', ruta: '/admin/horarios' },
  { icono: '⚠️', label: 'Malos Trabajos', ruta: '/admin/malos-trabajos' },
  { icono: '👤', label: 'Mi Perfil', ruta: '/admin/perfil' },
  { icono: '🔔', label: 'Notificaciones', ruta: '/admin/notificaciones' },
  { icono: '⚙️', label: 'Ajustes', ruta: '/admin/ajustes' },
];

interface AdminLayoutProps {
  children: React.ReactNode;
  /** Ruta activa para resaltar en el sidebar (ej: '/admin/monitoreo') */
  activo?: string;
}

export default function AdminLayout({ children, activo = '/admin' }: AdminLayoutProps) {
  return (
    <SidebarLayout activo={activo} items={ITEMS_ADMIN} titulo="Panel Municipal">
      {children}
    </SidebarLayout>
  );
}