import { Navigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';

/**
 * Ruta protegida exclusiva del Rol Administrador Municipal.
 *
 * - Si no hay sesión → redirige a /login
 * - Si la sesión existe pero el rol no es 'Administrador Municipalidad' → redirige a /home
 *
 * Espejo de ProtectedRootRoute (Root) para el rol Administrador Municipalidad.
 */
export default function ProtectedAdminRoute({ children }: { children: React.ReactNode }) {
  const { usuario, cargando } = useAuth();

  if (cargando) return null;
  if (!usuario) return <Navigate to="/login" replace />;
  if (usuario.rol !== 'Administrador Municipalidad') return <Navigate to="/home" replace />;

  return <>{children}</>;
}