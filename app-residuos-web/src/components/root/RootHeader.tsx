/**
 * RootHeader — header reutilizable del Rol Root.
 *
 * Encapsula la barra superior común del Panel Root:
 *   - Título de la sección
 *   - Badge "ROOT" (identidad del rol)
 *   - Indicador de última actualización (opcional)
 *   - Botón de refrescar (opcional)
 *
 * Reutilizado por todas las páginas del módulo Root para evitar
 * duplicar la estructura del dash-topbar. Usa las clases CSS
 * existentes de dashboard.css.
 */

interface RootHeaderProps {
  titulo: string;
  ultimaActualizacion?: string;
  cargando?: boolean;
  onRefrescar?: () => void;
}

export default function RootHeader({
  titulo,
  ultimaActualizacion,
  cargando = false,
  onRefrescar,
}: RootHeaderProps) {
  return (
    <div className="dash-topbar">
      <h1>{titulo}</h1>
      <div className="dash-topbar-actions">
        <span
          style={{
            padding: '4px 10px',
            borderRadius: '20px',
            background: 'rgba(220,38,38,0.18)',
            border: '1px solid rgba(220,38,38,0.4)',
            color: '#DC2626',
            fontSize: 10,
            fontWeight: 800,
            letterSpacing: 1,
          }}
        >
          ROOT
        </span>
        {!cargando && ultimaActualizacion && (
          <span style={{ fontSize: 11, color: 'rgba(255,255,255,0.4)' }}>
            {ultimaActualizacion}
          </span>
        )}
        {onRefrescar && (
          <button
            className="dash-icon-btn"
            onClick={cargando ? undefined : onRefrescar}
            title="Actualizar estadísticas"
            disabled={cargando}
          >
            {cargando ? '⏳' : '🔄'}
          </button>
        )}
      </div>
    </div>
  );
}