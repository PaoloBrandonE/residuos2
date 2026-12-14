/**
 * KPICard — tarjeta de indicador reutilizable para dashboards administrativos.
 *
 * Presenta un icono, un valor, una etiqueta y un badge de estado con estilos
 * consistentes del sistema (clases `dash-kpi-*` de dashboard.css).
 *
 * Replica exactamente el diseño Flutter de _buildKpiCard (home_screen.dart):
 *   - Skeleton de carga (bloque gris en lugar del valor mientras carga)
 *   - Icono superior con color de fondo suave
 *   - Valor en grande + label + badge de tendencia
 *
 * Uso:
 *   <KPICard
 *     icono="👥"
 *     titulo="Usuarios"
 *     valor={12}
 *     badge="real"
 *     color="#9333EA"
 *     cargando={cargando}
 *     error={error != null}
 *     onClic={irAUsuarios}
 *   />
 */

interface KPICardProps {
  /** Emoji/icono de la tarjeta */
  icono: string;
  /** Etiqueta del indicador */
  titulo: string;
  /** Valor numérico o texto a mostrar */
  valor: string | number;
  /** Texto del badge inferior */
  badge: string;
  /** Color principal del icono/badge (hex, ej: '#9333EA') */
  color: string;
  /** Muestra skeleton (bloque gris) mientras carga — mismo que Flutter */
  cargando?: boolean;
  /** Badge muestra "Sin conexión" si hay error */
  error?: boolean;
  /** Acción al hacer clic en la tarjeta */
  onClic?: () => void;
  /** Color del badge (por defecto verde 'success') */
  badgeColor?: string;
}

export default function KPICard({
  icono,
  titulo,
  valor,
  badge,
  color,
  cargando = false,
  error = false,
  onClic,
  badgeColor = '#4ADE80',
}: KPICardProps) {
  return (
    <div className="dash-kpi-card" onClick={onClic}>
      <div className="dash-kpi-header">
        <span className="dash-kpi-icon" style={{ background: `${color}26` }}>
          {icono}
        </span>
      </div>
      {cargando ? (
        <div className="dash-kpi-skeleton" />
      ) : (
        <div className="dash-kpi-value">{valor}</div>
      )}
      <div className="dash-kpi-label">{titulo}</div>
      <span className="dash-kpi-badge" style={{ background: `${badgeColor}1A`, color: badgeColor }}>
        {error ? 'Sin conexión' : badge}
      </span>
    </div>
  );
}