/**
 * UpdateIndicator — indicador de actualización reutilizable.
 *
 * Replica el _buildIndicadorActualizacion de Flutter (home_screen.dart):
 *   - Punto de estado: naranja mientras actualiza, verde cuando está al día.
 *   - Texto: "Actualizando estadísticas…" / "Datos actualizados · HH:MM" / "Cargando datos…".
 *   - Acción "Actualizar" (deshabilitada mientras carga).
 *
 * Extraído como componente único para evitar duplicación entre
 * RootHeader y las páginas que consumen useRootStats.
 *
 * Uso:
 *   <UpdateIndicator
 *     cargando={cargando}
 *     ultimaActualizacion={ultimaActualizacion}
 *     onActualizar={refrescar}
 *   />
 */

interface UpdateIndicatorProps {
  /** Estado de carga (true → punto naranja + texto "Actualizando…") */
  cargando: boolean;
  /** Última actualización en formato "HH:MM" ('' si nunca se actualizó) */
  ultimaActualizacion: string;
  /** Acción al hacer clic en "Actualizar" */
  onActualizar: () => void;
  /** Color del punto cuando está al día (por defecto verde) */
  colorOk?: string;
  /** Color del punto mientras actualiza (por defecto naranja) */
  colorCargando?: string;
  /** Color del texto de acción (por defecto morado #9333EA) */
  colorAccion?: string;
}

export default function UpdateIndicator({
  cargando,
  ultimaActualizacion,
  onActualizar,
  colorOk = '#4ADE80',
  colorCargando = '#F59E0B',
  colorAccion = '#9333EA',
}: UpdateIndicatorProps) {
  const texto = cargando
    ? 'Actualizando estadísticas…'
    : ultimaActualizacion !== ''
      ? `Datos actualizados · ${ultimaActualizacion}`
      : 'Cargando datos…';

  return (
    <div className="dash-update-indicator">
      <span className="dash-update-dot" style={{ background: cargando ? colorCargando : colorOk }} />
      <span className="dash-update-text">{texto}</span>
      <span className="dash-update-spacer" />
      <button
        className="dash-update-action"
        style={{ color: cargando ? 'rgba(255,255,255,0.2)' : colorAccion }}
        disabled={cargando}
        onClick={onActualizar}
      >
        Actualizar
      </button>
    </div>
  );
}