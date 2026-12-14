interface AdminHeaderProps {
  titulo: string;
  ultimaActualizacion?: string;
  cargando?: boolean;
  onRefrescar?: () => void;
}

export default function AdminHeader({
  titulo,
  ultimaActualizacion,
  cargando = false,
  onRefrescar,
}: AdminHeaderProps) {
  return (
    <div className="dash-topbar">
      <h1>{titulo}</h1>
      <div className="dash-topbar-actions">
        <span
          style={{
            padding: '4px 10px',
            borderRadius: '20px',
            background: 'rgba(14,165,233,0.18)',
            border: '1px solid rgba(14,165,233,0.4)',
            color: '#0EA5E9',
            fontSize: 10,
            fontWeight: 800,
            letterSpacing: 1,
          }}
        >
          ADMIN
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