import { Navigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';

/**
 * Ruta protegida exclusiva del Rol Root.
 *
 * - Si no hay sesión → redirige a /login
 * - Si la sesión existe pero el rol no es 'Root' → redirige a /home
 *
 * Usa el AuthContext existente (sin modificarlo).
 */
export default function ProtectedRootRoute({ children }: { children: React.ReactNode }) {
  const { usuario, cargando } = useAuth();

  if (cargando) return null;
  if (!usuario) return <Navigate to="/login" replace />;
  if (usuario.rol !== 'Root') return <Navigate to="/home" replace />;

  return <>{children}</>;
}