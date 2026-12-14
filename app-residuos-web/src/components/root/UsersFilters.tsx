import type { RootUserFilters, RootRolModel } from '../../models/userModels';

/**
 * UsersFilters — barra de búsqueda y filtros del Gestor Global de Usuarios.
 *
 * - Búsqueda por nombre/email
 * - Filtro por rol (dinámico desde tabla roles)
 * - Filtro por estado
 */
interface UsersFiltersProps {
  filtros: RootUserFilters;
  roles: RootRolModel[];
  onChange: (filtros: RootUserFilters) => void;
  onBuscar?: () => void;
  deshabilitado?: boolean;
}

export default function UsersFilters({
  filtros,
  roles,
  onChange,
  onBuscar,
  deshabilitado = false,
}: UsersFiltersProps) {
  return (
    <div className="users-filters">
      {/* Búsqueda por nombre o email */}
      <div className="users-search">
        <span className="users-search-icon">🔍</span>
        <input
          type="text"
          className="users-search-input"
          placeholder="Buscar por nombre o email..."
          value={filtros.busqueda}
          disabled={deshabilitado}
          onChange={(e) => onChange({ ...filtros, busqueda: e.target.value })}
          onKeyDown={(e) => {
            if (e.key === 'Enter' && onBuscar) onBuscar();
          }}
        />
      </div>

      {/* Filtro por rol — dinámico desde tabla roles */}
      <select
        className="users-filter-select"
        value={filtros.rol}
        disabled={deshabilitado}
        onChange={(e) => onChange({ ...filtros, rol: e.target.value })}
      >
        <option value="todos">Todos los roles</option>
        {roles.map((r) => (
          <option key={r.idRol} value={r.nombre}>
            {r.nombre}
          </option>
        ))}
      </select>

      {/* Filtro por estado */}
      <select
        className="users-filter-select"
        value={filtros.estado}
        disabled={deshabilitado}
        onChange={(e) =>
          onChange({
            ...filtros,
            estado: e.target.value as RootUserFilters['estado'],
          })
        }
      >
        <option value="todos">Todos los estados</option>
        <option value="activos">Activos</option>
        <option value="inactivos">Inactivos</option>
      </select>

      {/* Botón buscar (opcional) */}
      {onBuscar && (
        <button className="users-btn" disabled={deshabilitado} onClick={onBuscar}>
          Buscar
        </button>
      )}
    </div>
  );
}