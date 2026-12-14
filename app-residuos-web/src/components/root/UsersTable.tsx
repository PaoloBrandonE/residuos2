import type { RootUserModel, RootRolModel } from '../../models/userModels';

/**
 * UsersTable — tabla del Gestor Global de Usuarios (Rol Root).
 *
 * Muestra: Avatar, Nombre completo, Email, Rol (selector dinámico),
 * Estado (switch) y Fecha de registro.
 *
 * El selector de rol por fila actualiza inmediatamente vía
 * PATCH /api/users/:id (endpoint existente).
 */
interface UsersTableProps {
  usuarios: RootUserModel[];
  roles: RootRolModel[];
  cargando?: boolean;
  onVerDetalle?: (usuario: RootUserModel) => void;
  onCambiarRol?: (usuario: RootUserModel, rol: string) => void;
  onCambiarEstado?: (usuario: RootUserModel) => void;
  deshabilitado?: boolean;
}

function inicial(nombre: string): string {
  return nombre.trim().charAt(0).toUpperCase() || 'U';
}

function formatearFecha(fecha: string | null): string {
  if (!fecha) return '—';
  const d = new Date(fecha);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('es-PE', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

export default function UsersTable({
  usuarios,
  roles,
  cargando = false,
  onVerDetalle,
  onCambiarRol,
  onCambiarEstado,
  deshabilitado = false,
}: UsersTableProps) {
  if (cargando) {
    return (
      <div className="users-loading">
        <div className="users-spinner" />
        <p>Cargando usuarios...</p>
      </div>
    );
  }

  if (usuarios.length === 0) {
    return (
      <div className="users-empty">
        <span className="users-empty-icon">👥</span>
        <p>No se encontraron usuarios.</p>
      </div>
    );
  }

  return (
    <div className="users-table-wrap">
      <table className="users-table">
        <thead>
          <tr>
            <th>Usuario</th>
            <th>Email</th>
            <th>Rol</th>
            <th>Estado</th>
            <th>Registro</th>
            <th className="users-actions-col">Acciones</th>
          </tr>
        </thead>
        <tbody>
          {usuarios.map((u) => (
            <tr key={u.id} className={u.activo ? '' : 'users-row-inactive'}>
              {/* Avatar + Nombre */}
              <td>
                <div className="users-cell-user" onClick={() => onVerDetalle?.(u)}>
                  <div className={`users-avatar ${u.activo ? 'activo' : 'inactivo'}`}>
                    {u.avatarUrl ? (
                      <img src={u.avatarUrl} alt={u.nombreCompleto || u.email} />
                    ) : (
                      inicial(u.nombreCompleto || u.email)
                    )}
                  </div>
                  <div className="users-cell-info">
                    <span className="users-cell-name">{u.nombreCompleto || u.email}</span>
                    {!u.nombreCompleto && (
                      <span className="users-cell-hint">Sin perfil</span>
                    )}
                  </div>
                </div>
              </td>

              {/* Email */}
              <td className="users-cell-email">{u.email}</td>

              {/* Rol — selector dinámico */}
              <td>
                <select
                  className="users-rol-select"
                  value={u.rol}
                  disabled={deshabilitado}
                  onChange={(e) => onCambiarRol?.(u, e.target.value)}
                  title="Cambiar rol"
                >
                  {roles.map((r) => (
                    <option key={r.idRol} value={r.nombre}>
                      {r.nombre}
                    </option>
                  ))}
                </select>
              </td>

              {/* Estado */}
              <td>
                <div className="users-cell-estado">
                  <span className={`users-badge ${u.activo ? 'badge-activo' : 'badge-inactivo'}`}>
                    {u.activo ? 'Activo' : 'Inactivo'}
                  </span>
                  {onCambiarEstado && (
                    <label className="users-switch">
                      <input
                        type="checkbox"
                        checked={u.activo}
                        disabled={deshabilitado}
                        onChange={() => onCambiarEstado(u)}
                      />
                      <span className="users-slider" />
                    </label>
                  )}
                </div>
              </td>

              {/* Fecha de registro */}
              <td className="users-cell-fecha">{formatearFecha(u.fechaRegistro)}</td>

              {/* Acciones */}
              <td>
                <div className="users-actions">
                  <button
                    className="users-detail-btn"
                    onClick={() => onVerDetalle?.(u)}
                    title="Ver detalle"
                  >
                    👁️
                  </button>
                </div>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}