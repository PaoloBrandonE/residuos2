import type { RootUserModel } from '../../models/userModels';

/**
 * UsersDetailModal — modal de detalle del Gestor Global de Usuarios.
 * Muestra toda la información del usuario seleccionado.
 */
interface UsersDetailModalProps {
  usuario: RootUserModel | null;
  onCerrar: () => void;
  onEditar: (usuario: RootUserModel) => void;
}

function formatearFechaCompleta(fecha: string | null): string {
  if (!fecha) return '—';
  const d = new Date(fecha);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('es-PE', {
    day: '2-digit',
    month: 'long',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function inicial(nombre: string): string {
  return nombre.trim().charAt(0).toUpperCase() || 'U';
}

export default function UsersDetailModal({
  usuario,
  onCerrar,
  onEditar,
}: UsersDetailModalProps) {
  if (!usuario) return null;

  return (
    <div className="users-modal-overlay" onClick={onCerrar}>
      <div className="users-modal" onClick={(e) => e.stopPropagation()}>
        <div className="users-modal-header">
          <div className="users-modal-avatar">
            {usuario.avatarUrl ? (
              <img src={usuario.avatarUrl} alt={usuario.nombreCompleto || usuario.email} />
            ) : (
              inicial(usuario.nombreCompleto || usuario.email)
            )}
          </div>
          <div>
            <h3 className="users-modal-title">{usuario.nombreCompleto || 'Usuario'}</h3>
            <p className="users-modal-email">{usuario.email}</p>
          </div>
          <button className="users-modal-cerrar" onClick={onCerrar} aria-label="Cerrar">
            ✕
          </button>
        </div>

        <div className="users-modal-body">
          <div className="users-detail-row">
            <span className="users-detail-label">Rol</span>
            <span className="users-detail-value">
              <span className="users-badge badge-rol">{usuario.rol}</span>
            </span>
          </div>
          <div className="users-detail-row">
            <span className="users-detail-label">Estado</span>
            <span className="users-detail-value">
              <span className={`users-badge ${usuario.activo ? 'badge-activo' : 'badge-inactivo'}`}>
                {usuario.activo ? 'Activo' : 'Inactivo'}
              </span>
            </span>
          </div>
          <div className="users-detail-row">
            <span className="users-detail-label">ID</span>
            <span className="users-detail-value users-detail-mono">{usuario.id}</span>
          </div>
          <div className="users-detail-row">
            <span className="users-detail-label">Fecha de registro</span>
            <span className="users-detail-value">{formatearFechaCompleta(usuario.fechaRegistro)}</span>
          </div>
          <div className="users-detail-row">
            <span className="users-detail-label">Último acceso</span>
            <span className="users-detail-value">{formatearFechaCompleta(usuario.ultimoLogin)}</span>
          </div>
        </div>

        <div className="users-modal-actions">
          <button className="users-btn-cancel" onClick={onCerrar}>
            Cerrar
          </button>
          <button className="users-btn-save" onClick={() => onEditar(usuario)}>
            Editar
          </button>
        </div>
      </div>
    </div>
  );
}