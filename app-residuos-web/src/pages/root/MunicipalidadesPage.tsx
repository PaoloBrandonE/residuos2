import { useEffect } from 'react';
import { useLocation } from 'react-router-dom';
import RootLayout from '../../layouts/RootLayout';
import RootHeader from '../../components/root/RootHeader';
import { useMunicipalidades } from '../../hooks/useMunicipalidades';
import './modulos-root.css';

/** Pagina de Municipalidades - PREPARADA (FASE 6, sin backend real) */
export default function MunicipalidadesPage() {
  const location = useLocation();
  const { cargando, error, cargar } = useMunicipalidades(false);

  useEffect(() => { cargar(); }, [cargar]);

  return (
    <RootLayout activo={location.pathname}>
      <RootHeader titulo="Municipalidades" />
      <div className="mod-pendiente">
        <div className="mod-pendiente-icon">🏛️</div>
        <div className="mod-pendiente-titulo">Módulo preparado — backend pendiente</div>
        <div className="mod-pendiente-desc">
          No existe backend real para municipalidades. La arquitectura, interfaces,
          servicio y hook están listos para conectarse sin cambios.
        </div>
        <div className="mod-pendiente-endpoints">
          <code>GET /api/municipalidades</code>
          <code>POST /api/municipalidades</code>
          <code>PATCH /api/municipalidades/:id</code>
          <code>PATCH /api/municipalidades/:id/status</code>
        </div>
        {error && <div className="dash-error-banner" style={{ marginBottom: 16 }}>⚠️ {error}</div>}
        <button className="mod-pendiente-btn" onClick={cargar} disabled={cargando}>
          {cargando ? 'Verificando…' : 'Verificar backend'}
        </button>
      </div>
    </RootLayout>
  );
}