import { useState } from 'react';
import type { RootUserModel, RootRolModel } from '../../models/userModels';

/**
 * UsersEditModal — modal de edición del Gestor Global de Usuarios.
 *
 * Permite editar el rol y el estado del usuario usando los endpoints
 * existentes (PATCH /api/users/:id y PATCH /api/users/:id/status).
 */
interface UsersEditModalProps {
  usuario: RootUserModel;
  roles: RootRolModel[];
  onCerrar: () => void;
  onGuardar: (
    usuario: RootUserModel,
    cambios: { rol?: string; activo?: boolean }
  ) => Promise<{ ok: boolean; error: string | null }>;
}

export default function UsersEditModal({
  usuario,
  roles,
  onCerrar,
  onGuardar,
}: UsersEditModalProps) {
  const [rol, setRol] = useState(usuario.rol);
  const [activo, setActivo] = useState(usuario.activo);
  const [guardando, setGuardando] = useState(false);

  const handleGuardar = async () => {
    setGuardando(true);
    const cambios: { rol?: string; activo?: boolean } = {};
    if (rol !== usuario.rol) cambios.rol = rol;
    if (activo !== usuario.activo) cambios.activo = activo;

    const res = await onGuardar(usuario, cambios);
    if (res.ok) onCerrar();
    // El error se muestra vía Toast en la página
    setGuardando(false);
  };

  return (
    <div className="users-modal-overlay" onClick={onCerrar}>
      <div className="users-modal" onClick={(e) => e.stopPropagation()}>
        <div className="users-modal-header">
          <div>
            <h3 className="users-modal-title">Editar usuario</h3>
            <p className="users-modal-email">{usuario.email}</p>
          </div>
          <button className="users-modal-cerrar" onClick={onCerrar} aria-label="Cerrar">
            ✕
          </button>
        </div>

        <div className="users-modal-body">
          <div className="users-detail-row">
            <span className="users-detail-label">Nombre</span>
            <span className="users-detail-value">{usuario.nombreCompleto || usuario.email}</span>
          </div>

          <div className="users-edit-field">
            <label className="users-edit-label">Rol *</label>
            <select
              className="users-edit-select"
              value={rol}
              onChange={(e) => setRol(e.target.value)}
            >
              {roles.map((r) => (
                <option key={r.idRol} value={r.nombre}>
                  {r.nombre}
                </option>
              ))}
            </select>
          </div>

          <div className="users-edit-field">
            <label className="users-edit-label">Estado</label>
            <div className="users-edit-estado">
              <span className={`users-badge ${activo ? 'badge-activo' : 'badge-inactivo'}`}>
                {activo ? 'Activo' : 'Inactivo'}
              </span>
              <label className="users-switch">
                <input
                  type="checkbox"
                  checked={activo}
                  onChange={(e) => setActivo(e.target.checked)}
                />
                <span className="users-slider" />
              </label>
            </div>
          </div>
        </div>

        <div className="users-modal-actions">
          <button className="users-btn-cancel" onClick={onCerrar} disabled={guardando}>
            Cancelar
          </button>
          <button className="users-btn-save" onClick={handleGuardar} disabled={guardando}>
            {guardando ? 'Guardando...' : 'Guardar cambios'}
          </button>
        </div>
      </div>
    </div>
  );
}