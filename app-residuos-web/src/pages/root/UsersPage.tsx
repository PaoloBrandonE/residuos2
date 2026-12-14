import { useCallback, useMemo, useState } from 'react';
import RootLayout from '../../layouts/RootLayout';
import {
  FILTROS_INICIALES,
  filtrarUsuarios,
  useUsers,
} from '../../hooks/useUsers';
import UsersFilters from '../../components/root/UsersFilters';
import UsersTable from '../../components/root/UsersTable';
import UsersDetailModal from '../../components/root/UsersDetailModal';
import UsersEditModal from '../../components/root/UsersEditModal';
import Toast from '../../components/root/Toast';
import type { RootUserModel, RootUserFilters } from '../../models/userModels';
import './users.css';

/**
 * UsersPage — Gestor Global de Usuarios (Rol Root).
 *
 * Sustituye al antiguo módulo de Administradores: lista TODOS los
 * usuarios de la tabla users y permite buscar, filtrar, ver detalle,
 * editar, cambiar rol y activar/desactivar usando endpoints existentes.
 */
export default function UsersPage() {
  const { usuarios, roles, cargando, error, recargar, cambiarRol, cambiarEstado } = useUsers();

  const [filtros, setFiltros] = useState<RootUserFilters>(FILTROS_INICIALES);
  const [usuarioDetalle, setUsuarioDetalle] = useState<RootUserModel | null>(null);
  const [usuarioEditando, setUsuarioEditando] = useState<RootUserModel | null>(null);
  const [toast, setToast] = useState<{ mensaje: string; tipo: 'exito' | 'error' } | null>(null);

  const mostrarToast = useCallback((mensaje: string, tipo: 'exito' | 'error') => {
    setToast({ mensaje, tipo });
  }, []);

  const cerrarToast = useCallback(() => setToast(null), []);

  const listadoFiltrado = useMemo(
    () => filtrarUsuarios(usuarios, filtros),
    [usuarios, filtros]
  );

  /** Cambia el rol de un usuario desde el selector de la fila */
  const handleCambiarRol = useCallback(
    async (usuario: RootUserModel, rol: string) => {
      if (rol === usuario.rol) return;
      const res = await cambiarRol(usuario.id, rol);
      if (res.ok) {
        mostrarToast(`Rol actualizado a "${rol}"`, 'exito');
      } else {
        mostrarToast(res.error ?? 'No se pudo cambiar el rol.', 'error');
      }
    },
    [cambiarRol, mostrarToast]
  );

  /** Activa/desactiva un usuario desde el switch de la fila */
  const handleCambiarEstado = useCallback(
    async (usuario: RootUserModel) => {
      const nuevoEstado = !usuario.activo;
      const res = await cambiarEstado(usuario.id, nuevoEstado);
      if (res.ok) {
        mostrarToast(
          nuevoEstado ? 'Usuario activado' : 'Usuario desactivado',
          'exito'
        );
      } else {
        mostrarToast(res.error ?? 'No se pudo actualizar el estado.', 'error');
      }
    },
    [cambiarEstado, mostrarToast]
  );

  /** Guarda cambios del modal de edición (rol y/o estado) */
  const handleGuardarEdicion = useCallback(
    async (
      usuario: RootUserModel,
      cambios: { rol?: string; activo?: boolean }
    ) => {
      let ok = true;
      let errorFinal: string | null = null;

      if (cambios.rol !== undefined) {
        const res = await cambiarRol(usuario.id, cambios.rol);
        if (!res.ok) {
          ok = false;
          errorFinal = res.error;
        }
      }
      if (ok && cambios.activo !== undefined) {
        const res = await cambiarEstado(usuario.id, cambios.activo);
        if (!res.ok) {
          ok = false;
          errorFinal = res.error;
        }
      }

      if (ok) mostrarToast('Usuario actualizado correctamente', 'exito');
      else mostrarToast(errorFinal ?? 'No se pudo actualizar el usuario.', 'error');

      return { ok, error: errorFinal };
    },
    [cambiarRol, cambiarEstado, mostrarToast]
  );

  return (
    <RootLayout activo="/root/usuarios">
      <div className="dash-topbar">
        <h1>Usuarios</h1>
        <div className="dash-topbar-actions">
          <span
            style={{
              padding: '4px 10px',
              borderRadius: '20px',
              background: 'rgba(147,51,234,0.18)',
              border: '1px solid rgba(147,51,234,0.4)',
              color: '#A78BFA',
              fontSize: 10,
              fontWeight: 800,
              letterSpacing: 1,
            }}
          >
            MÓDULO ROOT
          </span>
          <button
            className="dash-icon-btn"
            onClick={() => recargar()}
            disabled={cargando}
            title="Refrescar listado"
          >
            {cargando ? '⏳' : '🔄'}
          </button>
        </div>
      </div>

      {error && (
        <div
          style={{
            padding: '12px 16px',
            marginBottom: 16,
            background: 'rgba(239,68,68,0.12)',
            border: '1px solid rgba(239,68,68,0.3)',
            borderRadius: 12,
            color: '#FCA5A5',
            fontFamily: "'Poppins', system-ui, sans-serif",
            fontSize: 13,
            display: 'flex',
            alignItems: 'center',
            gap: 10,
          }}
        >
          <span>⚠️</span>
          <span style={{ flex: 1 }}>{error}</span>
          <button
            onClick={() => recargar()}
            style={{
              background: 'rgba(239,68,68,0.2)',
              border: '1px solid rgba(239,68,68,0.4)',
              borderRadius: 8,
              color: '#FCA5A5',
              padding: '6px 12px',
              cursor: 'pointer',
              fontFamily: 'inherit',
              fontSize: 12,
              fontWeight: 600,
            }}
          >
            Reintentar
          </button>
        </div>
      )}

      <UsersFilters
        filtros={filtros}
        roles={roles}
        onChange={setFiltros}
        deshabilitado={cargando}
      />

      <div className="users-count">
        {cargando ? 'Cargando...' : `${listadoFiltrado.length} usuario(s) de ${usuarios.length}`}
      </div>

      <UsersTable
        usuarios={listadoFiltrado}
        roles={roles}
        cargando={cargando}
        onVerDetalle={setUsuarioDetalle}
        onCambiarRol={handleCambiarRol}
        onCambiarEstado={handleCambiarEstado}
        deshabilitado={cargando}
      />

      <UsersDetailModal
        usuario={usuarioDetalle}
        onCerrar={() => setUsuarioDetalle(null)}
        onEditar={(u) => {
          setUsuarioDetalle(null);
          setUsuarioEditando(u);
        }}
      />

      {usuarioEditando && (
        <UsersEditModal
          usuario={usuarioEditando}
          roles={roles}
          onCerrar={() => setUsuarioEditando(null)}
          onGuardar={handleGuardarEdicion}
        />
      )}

      {toast && <Toast mensaje={toast.mensaje} tipo={toast.tipo} onCerrar={cerrarToast} />}
    </RootLayout>
  );
}
