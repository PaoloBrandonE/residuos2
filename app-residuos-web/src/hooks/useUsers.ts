import { useCallback, useEffect, useState } from 'react';
import { userService } from '../services/userService';
import type { RootRolModel, RootUserModel, RootUserFilters } from '../models/userModels';

/**
 * useUsers — hook del Gestor Global de Usuarios (Rol Root).
 *
 * Carga usuarios (tabla users) vía GET /api/users (+ /api/usuarios para nombre)
 * y roles dinámicos vía GET /api/roles.
 *
 * Acciones: cambiar rol (PATCH /api/users/:id) y activar/desactivar
 * (PATCH /api/users/:id/status), con actualización local del listado.
 */
export function useUsers() {
  const [usuarios, setUsuarios] = useState<RootUserModel[]>([]);
  const [roles, setRoles] = useState<RootRolModel[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);

    // Roles dinámicos (público) — no bloquea la lista
    const rolesRes = await userService.listarRoles();
    if (rolesRes.data.length > 0) setRoles(rolesRes.data);

    // Usuarios (principal)
    const usersRes = await userService.listarUsuarios();
    if (usersRes.error) {
      setError(usersRes.error);
    } else {
      setUsuarios(usersRes.data);
    }
    setCargando(false);
  }, []);

  useEffect(() => {
    cargar();
  }, [cargar]);

  /** Cambia rol de un usuario y actualiza la lista local */
  const cambiarRol = useCallback(
    async (id: string, rol: string): Promise<{ ok: boolean; error: string | null }> => {
      const res = await userService.cambiarRol(id, rol);
      if (res.error || !res.data) {
        return { ok: false, error: res.error };
      }
      setUsuarios((prev) =>
        prev.map((u) =>
          u.id === id
            ? { ...u, rol: res.data!.rol, rolId: res.data!.rolId }
            : u
        )
      );
      return { ok: true, error: null };
    },
    []
  );

  /** Activa/desactiva un usuario y actualiza la lista local */
  const cambiarEstado = useCallback(
    async (id: string, activo: boolean): Promise<{ ok: boolean; error: string | null }> => {
      const res = await userService.cambiarEstado(id, activo);
      if (res.error || !res.data) {
        return { ok: false, error: res.error };
      }
      setUsuarios((prev) =>
        prev.map((u) => (u.id === id ? { ...u, activo: res.data!.activo } : u))
      );
      return { ok: true, error: null };
    },
    []
  );

  return {
    usuarios,
    roles,
    cargando,
    error,
    recargar: cargar,
    cambiarRol,
    cambiarEstado,
  };
}

/** Filtros por defecto del Gestor Global */
export const FILTROS_INICIALES: RootUserFilters = {
  busqueda: '',
  rol: 'todos',
  estado: 'todos',
};

/** Aplica búsqueda (nombre/email) y filtros (rol/estado) en memoria */
export function filtrarUsuarios(
  usuarios: RootUserModel[],
  filtros: RootUserFilters
): RootUserModel[] {
  const q = filtros.busqueda.trim().toLowerCase();

  return usuarios.filter((u) => {
    // Búsqueda por nombre o email
    if (q) {
      const hayCoincidencia =
        u.nombreCompleto.toLowerCase().includes(q) ||
        u.email.toLowerCase().includes(q);
      if (!hayCoincidencia) return false;
    }

    // Filtro por rol
    if (filtros.rol !== 'todos' && u.rol !== filtros.rol) return false;

    // Filtro por estado
    if (filtros.estado === 'activos' && !u.activo) return false;
    if (filtros.estado === 'inactivos' && u.activo) return false;

    return true;
  });
}