import { useState, useEffect, useCallback } from 'react';
import { monitoreoService } from '../../services/monitoreoService';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import UpdateIndicator from '../../components/root/UpdateIndicator';
import type {
  EstadisticasUsuariosModel,
  EstadisticasRutasModel,
  EstadisticasResiduosModel,
  EstadisticasAlertasModel,
} from '../../models/monitoreoModels';
import '../../screens/dashboard/dashboard.css';

const COLORES = ['#0EA5E9', '#10B981', '#9333EA', '#F59E0B', '#EF4444', '#4ADE80', '#6B21A8', '#F97316'];

function horaActual(): string {
  const d = new Date();
  return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
}

function fechaInicioMes(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-01`;
}

function hoyISO(): string {
  return new Date().toISOString().split('T')[0];
}

function Barras({ items }: { items: Array<{ label: string; valor: number }> }) {
  const max = Math.max(...items.map((i) => i.valor), 1);
  return (
    <div style={{ display: 'flex', alignItems: 'flex-end', gap: 8, height: 120, marginTop: 12 }}>
      {items.map((item, i) => (
        <div key={item.label} style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 6, minWidth: 0 }}>
          <div style={{ fontSize: 10, color: 'rgba(255,255,255,0.6)', fontWeight: 700 }}>{item.valor}</div>
          <div
            style={{
              width: '100%',
              maxWidth: 42,
              height: `${Math.max((item.valor / max) * 90, 4)}px`,
              background: `linear-gradient(180deg, ${COLORES[i % COLORES.length]}, ${COLORES[i % COLORES.length]}66)`,
              borderRadius: '6px 6px 0 0',
            }}
          />
          <div style={{ fontSize: 10, color: 'rgba(255,255,255,0.45)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 60 }}>
            {item.label}
          </div>
        </div>
      ))}
    </div>
  );
}

function Panel({ titulo, icono, children }: { titulo: string; icono: string; children: React.ReactNode }) {
  return (
    <div style={{ padding: 16, background: 'rgba(255,255,255,0.05)', borderRadius: 16, border: '1px solid rgba(255,255,255,0.08)', marginBottom: 14 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 14 }}>
        <span style={{ fontSize: 18 }}>{icono}</span>
        <span style={{ fontSize: 15, fontWeight: 700, color: '#fff' }}>{titulo}</span>
      </div>
      {children}
    </div>
  );
}

function Fila({ etiqueta, valor }: { etiqueta: string; valor: string | number }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingBottom: 7, marginBottom: 7, borderBottom: '1px solid rgba(255,255,255,0.04)' }}>
      <span style={{ fontSize: 12, color: 'rgba(255,255,255,0.6)' }}>{etiqueta}</span>
      <span style={{ fontSize: 13, fontWeight: 700, color: '#fff' }}>{valor}</span>
    </div>
  );
}

export default function AdminEstadisticasPage() {
  const [usuarios, setUsuarios] = useState<EstadisticasUsuariosModel | null>(null);
  const [rutas, setRutas] = useState<EstadisticasRutasModel | null>(null);
  const [residuos, setResiduos] = useState<EstadisticasResiduosModel | null>(null);
  const [alertas, setAlertas] = useState<EstadisticasAlertasModel | null>(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [ultimaActualizacion, setUltimaActualizacion] = useState('');

  const cargar = useCallback(async () => {
    setCargando(true);
    setError(null);
    const [r1, r2, r3, r4] = await Promise.all([
      monitoreoService.obtenerEstadisticasUsuarios(),
      monitoreoService.obtenerEstadisticasRutas(),
      monitoreoService.obtenerEstadisticasResiduos({ desde: fechaInicioMes(), hasta: hoyISO() }),
      monitoreoService.obtenerEstadisticasAlertas(),
    ]);
    setUsuarios(r1.data);
    setRutas(r2.data);
    setResiduos(r3.data);
    setAlertas(r4.data);
    const errores = [r1.error, r2.error, r3.error, r4.error].filter(Boolean).join(' · ');
    setError(errores || null);
    setUltimaActualizacion(horaActual());
    setCargando(false);
  }, []);

  useEffect(() => { cargar(); }, [cargar]);

  const porRol = usuarios?.usuariosPorRol ?? [];
  const porZona = rutas?.rutasPorZona ?? [];
  const porTipo = residuos?.residuosPorTipo ?? [];
  const porTipoAlertas = alertas?.porTipo ?? [];
  const porMes = residuos?.residuosPorMes ?? [];

  return (
    <AdminLayout activo="/admin/estadisticas">
      <AdminHeader
        titulo="Estadísticas municipales"
        ultimaActualizacion={ultimaActualizacion ? `Datos actualizados · ${ultimaActualizacion}` : ''}
        cargando={cargando}
        onRefrescar={cargar}
      />

      <UpdateIndicator cargando={cargando} ultimaActualizacion={ultimaActualizacion} onActualizar={cargar} colorAccion="#9333EA" />

      {error && <div className="dash-error-banner">⚠️ {error}</div>}

      {cargando && !usuarios ? (
        <div className="dash-kpi-grid">
          {Array.from({ length: 4 }).map((_, i) => (
            <div key={i} className="dash-kpi-card" style={{ height: 120 }}>
              <div className="dash-kpi-skeleton" />
            </div>
          ))}
        </div>
      ) : (
        <>
          <div className="dash-kpi-grid">
            <div className="dash-kpi-card">
              <div className="dash-kpi-header">
                <span className="dash-kpi-icon" style={{ background: '#9333EA22' }}>👥</span>
              </div>
              <div className="dash-kpi-value">{usuarios?.totalUsuarios ?? 0}</div>
              <div className="dash-kpi-label">Usuarios</div>
              <span className="dash-kpi-badge" style={{ background: '#4ADE801A', color: '#4ADE80' }}>
                {usuarios?.usuariosActivos ?? 0} activos
              </span>
            </div>
            <div className="dash-kpi-card">
              <div className="dash-kpi-header">
                <span className="dash-kpi-icon" style={{ background: '#10B98122' }}>🛣️</span>
              </div>
              <div className="dash-kpi-value">{rutas?.rutasActivas ?? 0}</div>
              <div className="dash-kpi-label">Rutas activas</div>
              <span className="dash-kpi-badge" style={{ background: '#4ADE801A', color: '#4ADE80' }}>
                {rutas?.totalRutas ?? 0} total
              </span>
            </div>
            <div className="dash-kpi-card">
              <div className="dash-kpi-header">
                <span className="dash-kpi-icon" style={{ background: '#0EA5E922' }}>♻️</span>
              </div>
              <div className="dash-kpi-value">{(residuos?.totalKg ?? 0).toFixed(0)} kg</div>
              <div className="dash-kpi-label">Residuos registrados</div>
              <span className="dash-kpi-badge" style={{ background: '#4ADE801A', color: '#4ADE80' }}>
                {residuos?.reportesCiudadanos.total ?? 0} reportes
              </span>
            </div>
            <div className="dash-kpi-card">
              <div className="dash-kpi-header">
                <span className="dash-kpi-icon" style={{ background: '#EF444422' }}>🚨</span>
              </div>
              <div className="dash-kpi-value">{alertas?.hoy ?? 0}</div>
              <div className="dash-kpi-label">Alertas hoy</div>
              <span className="dash-kpi-badge" style={{ background: '#EF44441A', color: '#EF4444' }}>
                {alertas?.sinLeer ?? 0} sin leer
              </span>
            </div>
          </div>

          <Panel titulo="Usuarios" icono="👥">
            <Fila etiqueta="Total" valor={usuarios?.totalUsuarios ?? 0} />
            <Fila etiqueta="Activos" valor={usuarios?.usuariosActivos ?? 0} />
            <Fila etiqueta="Inactivos" valor={usuarios?.usuariosInactivos ?? 0} />
            {porRol.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '10px 0 6px' }}>
                  Por rol
                </div>
                {porRol.map((x) => <Fila key={x.nombre} etiqueta={x.nombre} valor={x.total} />)}
              </>
            )}
            {usuarios && usuarios.registrosPorMes.length > 0 && (
              <Barras items={usuarios.registrosPorMes.map((m) => ({ label: m.mes, valor: m.total }))} />
            )}
          </Panel>

          <Panel titulo="Rutas" icono="🛣️">
            <Fila etiqueta="Total" valor={rutas?.totalRutas ?? 0} />
            <Fila etiqueta="Activas" valor={rutas?.rutasActivas ?? 0} />
            <Fila etiqueta="Inactivas" valor={rutas?.rutasInactivas ?? 0} />
            <Fila etiqueta="Promedio de puntos por ruta" valor={rutas?.promedioPuntosPorRuta ?? 0} />
            {porZona.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '10px 0 6px' }}>
                  Por zona
                </div>
                {porZona.map((x) => <Fila key={x.nombre} etiqueta={x.nombre} valor={x.total} />)}
              </>
            )}
            {rutas && rutas.detalle.length > 0 && (
              <Barras items={rutas.detalle.slice(0, 8).map((d) => ({ label: d.nombre, valor: d.numPuntos }))} />
            )}
          </Panel>

          <Panel titulo="Residuos e incidencias" icono="♻️">
            <Fila etiqueta="Kg registrados" valor={(residuos?.totalKg ?? 0).toFixed(1)} />
            <Fila etiqueta="Recolecciones registradas" valor={residuos?.totalRecolecciones ?? 0} />
            <Fila etiqueta="Reportes ciudadanos" valor={residuos?.reportesCiudadanos.total ?? 0} />
            {residuos && residuos.reportesCiudadanos.porEstado.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '10px 0 6px' }}>
                  Reportes por estado
                </div>
                {residuos.reportesCiudadanos.porEstado.map((x) => <Fila key={x.nombre} etiqueta={x.nombre} valor={x.total} />)}
              </>
            )}
            {porTipo.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '10px 0 6px' }}>
                  Incidencias por tipo
                </div>
                {porTipo.map((x) => <Fila key={x.tipo} etiqueta={x.tipo} valor={x.total} />)}
                <Barras items={porTipo.map((x) => ({ label: x.tipo, valor: x.total }))} />
              </>
            )}
            {porMes.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '14px 0 6px' }}>
                  Reportes por mes
                </div>
                <Barras items={porMes.map((m) => ({ label: m.mes, valor: m.total }))} />
              </>
            )}
          </Panel>

          <Panel titulo="Alertas" icono="🚨">
            <Fila etiqueta="Total" valor={alertas?.total ?? 0} />
            <Fila etiqueta="Sin leer" valor={alertas?.sinLeer ?? 0} />
            <Fila etiqueta="Generadas hoy" valor={alertas?.hoy ?? 0} />
            {porTipoAlertas.length > 0 && (
              <>
                <div style={{ fontSize: 12, fontWeight: 600, color: 'rgba(255,255,255,0.7)', margin: '10px 0 6px' }}>
                  Por tipo
                </div>
                {porTipoAlertas.map((x) => <Fila key={x.nombre} etiqueta={x.nombre} valor={x.total} />)}
                <Barras items={porTipoAlertas.map((x) => ({ label: x.nombre, valor: x.total }))} />
              </>
            )}
          </Panel>
        </>
      )}
    </AdminLayout>
  );
}