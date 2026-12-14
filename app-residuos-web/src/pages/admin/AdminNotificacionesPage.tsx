import { useCallback, useEffect, useState } from 'react';
import { notificacionesService } from '../../services/notificacionesService';
import type { NotificacionModel } from '../../services/notificacionesService';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import '../../screens/notificaciones/notificaciones.css';

/** Tiempo relativo: "Ahora", "Hace X min", "Hace X h", "Hace X d" */
function tiempoRelativo(fechaStr: string): string {
  try {
    const fecha = new Date(fechaStr);
    if (Number.isNaN(fecha.getTime())) return '';
    const diff = Date.now() - fecha.getTime();
    const seg = Math.floor(diff / 1000);
    if (seg < 60) return 'Ahora';
    const min = Math.floor(seg / 60);
    if (min < 60) return `Hace ${min} min`;
    const h = Math.floor(min / 60);
    if (h < 24) return `Hace ${h} h`;
    const d = Math.floor(h / 24);
    if (d < 7) return `Hace ${d} d`;
    return `${fecha.getDate()}/${fecha.getMonth() + 1}/${fecha.getFullYear()}`;
  } catch {
    return '';
  }
}

export default function AdminNotificacionesPage() {
  const [items, setItems] = useState<NotificacionModel[]>([]);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const { notificaciones, error } = await notificacionesService.listarNotificaciones({ limit: 50 });
    setCargando(false);
    if (error) {
      setError(error);
    } else {
      setItems(notificaciones ?? []);
    }
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const noLeidas = items.filter((n) => !n.leida).length;

  const marcarLeida = async (n: NotificacionModel) => {
    if (n.leida) return;
    const prev = items;
    setItems(items.map((x) => (x.id === n.id ? { ...x, leida: true } : x)));
    const err = await notificacionesService.marcarLeida(n.id);
    if (err) setItems(prev);
  };

  const marcarTodas = async () => {
    const err = await notificacionesService.marcarTodasLeidas();
    if (err) {
      setError(err);
    } else {
      setItems(items.map((n) => ({ ...n, leida: true })));
    }
  };

  return (
    <AdminLayout activo="/admin/notificaciones">
      <AdminHeader
        titulo="Notificaciones"
        cargando={cargando}
        onRefrescar={cargar}
      />

      <div className="dash-topbar-actions" style={{ marginBottom: 16, justifyContent: 'space-between', display: 'flex', alignItems: 'center' }}>
        <div>
          {noLeidas > 0 && (
            <span className="nt-contador">{noLeidas} sin leer</span>
          )}
        </div>
        {noLeidas > 0 && (
          <button className="nt-btn" onClick={marcarTodas}>✓ Marcar todas</button>
        )}
      </div>

      {cargando ? (
        <div className="nt-estado">
          <div className="nt-loading-spinner" />
          <div className="nt-estado-titulo">Cargando notificaciones…</div>
        </div>
      ) : error ? (
        <div className="nt-estado">
          <div className="nt-estado-icon">⚠️</div>
          <div className="nt-estado-titulo">No se pudieron cargar las notificaciones</div>
          <div className="nt-estado-sub">{error}</div>
          <button className="nt-reintentar-btn" onClick={cargar}>Reintentar</button>
        </div>
      ) : items.length === 0 ? (
        <div className="nt-estado">
          <div className="nt-estado-icon">🔔</div>
          <div className="nt-estado-titulo">No tienes notificaciones</div>
          <div className="nt-estado-sub">Aquí verás los avisos del sistema municipal.</div>
        </div>
      ) : (
        <div className="nt-lista">
          {items.map((n) => (
            <div
              key={n.id}
              className={`nt-card ${n.leida ? 'leida' : 'no-leida'}`}
              onClick={() => marcarLeida(n)}
            >
              <div className="nt-card-header">
                <span
                  className="nt-card-dot"
                  style={{ background: n.leida ? 'rgba(255,255,255,0.2)' : '#0EA5E9' }}
                />
                <span className="nt-card-titulo">{n.titulo || 'Notificación'}</span>
                <span className="nt-card-tiempo">{tiempoRelativo(n.createdAt)}</span>
              </div>
              <div className="nt-card-mensaje">{n.mensaje}</div>
              <div className="nt-card-meta">
                {n.tipo && <span>Tipo: {n.tipo}</span>}
                {n.canal && <span>Canal: {n.canal}</span>}
              </div>
            </div>
          ))}
        </div>
      )}
    </AdminLayout>
  );
}