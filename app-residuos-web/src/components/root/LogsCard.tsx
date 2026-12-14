/**
 * LogsCard — panel de registros reutilizable para dashboards administrativos.
 *
 * Actualmente muestra datos mock (4 registros fijos del MVP Root), siguiendo
 * la misma estructura de `_mostrarLogs` en HomeScreen (Flutter). Es reutilizable
 * para futuras pantallas administrativas: recibe los registros como prop.
 *
 * Uso:
 *   <LogsCard registros={LOGS_MOCK} />
 */

export interface LogEntry {
  icono: string;
  titulo: string;
  tiempo: string;
  color: string;
}

/** Registros mock del MVP Root — espejo de HomeScreen._mostrarLogs (Flutter) */
export const LOGS_MOCK: LogEntry[] = [
  { icono: '🕐', titulo: 'Usuario Root inició sesión.', tiempo: '10:42', color: '#F59E0B' },
  { icono: '🕐', titulo: 'Municipalidad Cusco registrada.', tiempo: '10:35', color: '#F59E0B' },
  { icono: '🕐', titulo: 'Administrador actualizado.', tiempo: '10:12', color: '#F59E0B' },
  { icono: '🕐', titulo: 'Usuario deshabilitado.', tiempo: '09:58', color: '#F59E0B' },
];

interface LogsCardProps {
  /** Registros a mostrar. Si no se provee, usa LOGS_MOCK. */
  registros?: LogEntry[];
  /** Título del panel */
  titulo?: string;
  /** Muestra mensaje de error en lugar de los logs */
  error?: boolean;
}

export default function LogsCard({
  registros = LOGS_MOCK,
  titulo = 'Logs',
  error = false,
}: LogsCardProps) {
  return (
    <div className="dash-actividad">
      <div className="dash-actividad-header">
        <span className="dash-actividad-title">{titulo}</span>
      </div>

      {error ? (
        <div style={{ padding: '20px', textAlign: 'center', color: '#EF4444', fontSize: 12 }}>
          No se pudieron cargar los datos del panel.
        </div>
      ) : (
        registros.map((log) => (
          <div key={log.titulo} className="dash-actividad-item">
            <span className="dash-actividad-icon" style={{ background: `${log.color}1F` }}>
              {log.icono}
            </span>
            <div className="dash-actividad-info">
              <div className="dash-actividad-titulo">{log.titulo}</div>
            </div>
            <span style={{ color: 'rgba(255,255,255,0.3)', fontSize: 11, flexShrink: 0 }}>
              {log.tiempo}
            </span>
          </div>
        ))
      )}
    </div>
  );
}