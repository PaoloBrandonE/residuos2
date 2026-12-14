import SidebarLayout from '../components/common/SidebarLayout';

/**
 * Shared shell for every Root page. Each navigation item targets a route
 * registered in App.tsx and is guarded by ProtectedRootRoute.
 */
interface NavItem {
  icono: string;
  label: string;
  ruta: string;
}

const ITEMS_ROOT: NavItem[] = [
  { icono: '🛡️', label: 'Panel Root', ruta: '/root' },
  { icono: '🏛️', label: 'Municipalidades', ruta: '/root/municipalidades' },
  { icono: '👥', label: 'Administradores', ruta: '/root/administradores' },
  { icono: '👥', label: 'Usuarios', ruta: '/root/usuarios' },
  { icono: '👤', label: 'Mi Perfil', ruta: '/root/perfil' },
];

interface RootLayoutProps {
  children: React.ReactNode;
  activo?: string;
}

export default function RootLayout({ children, activo = '/root' }: RootLayoutProps) {
  return (
    <SidebarLayout activo={activo} items={ITEMS_ROOT} titulo="Panel Root">
      {children}
    </SidebarLayout>
  );
}
