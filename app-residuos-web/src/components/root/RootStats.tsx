import KPICard from './KPICard';
import type { RootResumen } from '../../services/rootService';

/**
 * RootStats — grilla de KPIs reutilizable para el Panel Root.
 *
 * Recibe los datos reales del backend desde el Dashboard (via useRootStats),
 * evitando duplicar llamadas a la API. Los KPIs consumen:
 *   - GET /api/estadisticas/usuarios → KPI "Usuarios"
 *   - GET /api/estadisticas/rutas    → KPI "Rutas activas"
 * El KPI "Logs" permanece como mock (valor "4", badge "hoy").
 *
 * Reutilizable en futuras pantallas administrativas: los callbacks
 * de navegación son opcionales.
 *
 * Uso:
 *   <RootStats
 *     resumen={resumen}
 *     cargando={cargando}
 *     error={error}
 *     onClickUsuarios={() => navegar('/estadisticas/usuarios')}
 *     onClickRutas={() => navegar('/estadisticas/rutas')}
 *   />
 */

interface RootStatsProps {
  /** Resumen estadístico obtenido del hook useRootStats */
  resumen: RootResumen;
  /** Estado de carga */
  cargando: boolean;
  /** Mensaje de error (null si no hay) */
  error: string | null;
  /** Acción al hacer clic en el KPI de Usuarios */
  onClickUsuarios?: () => void;
  /** Acción al hacer clic en el KPI de Rutas activas */
  onClickRutas?: () => void;
}

export default function RootStats({
  resumen,
  cargando,
  error,
  onClickUsuarios,
  onClickRutas,
}: RootStatsProps) {
  return (
    <div className="dash-kpi-grid">
      {/* Usuarios — datos reales: GET /api/estadisticas/usuarios */}
      <KPICard
        icono="👥"
        titulo="Usuarios"
        valor={resumen.totalUsuarios}
        badge="real"
        color="#9333EA"
        cargando={cargando}
        error={error != null}
        onClic={onClickUsuarios}
      />

      {/* Rutas activas — datos reales: GET /api/estadisticas/rutas */}
      <KPICard
        icono="🛣️"
        titulo="Rutas activas"
        valor={resumen.rutasActivas}
        badge={resumen.rutasActivas > 0 ? 'activo' : 'sin datos'}
        color="#0EA5E9"
        cargando={cargando}
        error={error != null}
        onClic={onClickRutas}
      />

      {/* Logs — mock del MVP Root */}
      <KPICard
        icono="⚠️"
        titulo="Logs"
        valor="4"
        badge="hoy"
        color="#F59E0B"
      />
    </div>
  );
}