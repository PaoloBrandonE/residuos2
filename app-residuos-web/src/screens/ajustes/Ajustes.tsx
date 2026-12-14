import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { ajustesService } from '../../services/ajustesService';
import '../dashboard/dashboard.css';

const IDIOMAS = ['Español', 'Quechua', 'English'];
const NAVS: [string, string, string][] = [['🏠','Inicio','/home'],['📋','Mis reportes','/mis-reportes'],['⚠️','Nuevo reporte','/nuevo-reporte'],['🔔','Notificaciones','/notificaciones'],['📅','Horarios','/horarios'],['👤','Mi Perfil','/perfil']];

export default function Ajustes() {
  const nav = useNavigate();
  const { usuario, cerrarSesion } = useAuth();
  const [p, setP] = useState(ajustesService.cargar());
  const [c, setC] = useState(false);
  const U = (k: keyof typeof p, v: string | number | boolean) => {
    setP({ ...p, [k]: v as never });
    if (k === 'push') ajustesService.setPush(Boolean(v));
    else if (k === 'email') ajustesService.setEmail(Boolean(v));
    else if (k === 'sonido') ajustesService.setSonido(Boolean(v));
    else if (k === 'tamano') ajustesService.setTamano(Number(v));
    else if (k === 'idioma') ajustesService.setIdioma(String(v));
  };
  const sw = (on: boolean) => ({ width: 44, height: 24, borderRadius: 12, border: 'none', cursor: 'pointer', background: on ? '#10b981' : 'rgba(255,255,255,0.15)' });
  const kn = (on: boolean) => ({ width: 18, height: 18, borderRadius: '50%', bg: '#fff' as string, background: '#fff', transform: on ? 'translateX(20px)' : 'translateX(2px)', transition: 'transform .2s', display: 'block' as const });
  const card: any = { background: 'rgba(255,255,255,0.04)', borderRadius: 16, border: '1px solid rgba(255,255,255,0.08)', padding: 16, marginBottom: 12 };
  const fila: any = { display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '12px 0', borderBottom: '1px solid rgba(255,255,255,0.06)' };
  const T = (t: string, s: string) => <div><div style={{ fontSize: 13, fontWeight: 600 }}>{t}</div><div style={{ fontSize: 11, opacity: 0.5 }}>{s}</div></div>;
  const logout = async () => { await cerrarSesion(); nav('/login'); };
  const ini = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  return (
    <div className="dash-screen">
      <div className="dash-content">
        <aside className="dash-sidebar">
          <div className="dash-sidebar-user">
            <div className="dash-avatar">{usuario?.avatarUrl ? <img src={usuario.avatarUrl} alt="" /> : <span>{ini}</span>}</div>
            <div style={{ minWidth: 0 }}><div className="dash-avatar-text">{usuario?.nombre ?? 'Usuario'}</div><div className="dash-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div></div>
          </div>
          <nav className="dash-sidebar-nav">
            {NAVS.map(([i, l, r]) => <button key={l} className="dash-nav-item" onClick={() => nav(r)}><span>{i}</span> {l}</button>)}
            <button className="dash-nav-item active"><span>⚙️</span> Ajustes</button>
          </nav>
          <div className="dash-sidebar-footer"><button className="dash-logout-btn" onClick={() => setC(true)}><span>🚪</span> Cerrar sesión</button></div>
        </aside>
        <main className="dash-main" style={{ maxWidth: 620 }}>
          <div className="dash-topbar"><h1>Ajustes</h1></div>
          <div style={card}>
            <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 8 }}>🔔 Notificaciones</div>
            <div style={fila}>{T('Push', 'Alertas push')}<button style={sw(p.push)} onClick={() => U('push', !p.push)}><span style={kn(p.push)} /></button></div>
            <div style={fila}>{T('Email', 'Resúmenes')}<button style={sw(p.email)} onClick={() => U('email', !p.email)}><span style={kn(p.email)} /></button></div>
          </div>
          <div style={card}>
            <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 8 }}>🌐 Idioma</div>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              {IDIOMAS.map((i) => (
                <button key={i} onClick={() => U('idioma', i)} style={{ padding: '8px 14px', borderRadius: 10, border: '1px solid', fontFamily: 'inherit', fontSize: 12, cursor: 'pointer', background: p.idioma === i ? 'rgba(147,51,234,0.2)' : 'rgba(255,255,255,0.06)', borderColor: p.idioma === i ? '#9333ea' : 'rgba(255,255,255,0.15)', color: p.idioma === i ? '#b06ef5' : 'rgba(255,255,255,0.7)', fontWeight: p.idioma === i ? 700 : 400 }}>{i}</button>
              ))}
            </div>
          </div>
          <div style={card}>
            <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 8 }}>🔊 Sonido</div>
            <div style={fila}>{T('Sonidos', 'Sonido en acciones')}<button style={sw(p.sonido)} onClick={() => U('sonido', !p.sonido)}><span style={kn(p.sonido)} /></button></div>
          </div>
          <div style={card}>
            <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 8 }}>🔤 Tamaño de texto</div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <span>A</span>
              <input type="range" min={0.8} max={1.4} step={0.1} value={p.tamano} onChange={(e) => U('tamano', Number(e.target.value))} style={{ flex: 1, accentColor: '#9333ea' }} />
              <span style={{ fontSize: 17 }}>A</span>
              <span style={{ fontSize: 12, color: '#b06ef5', minWidth: 36, textAlign: 'right' }}>{Math.round(p.tamano * 100)}%</span>
            </div>
          </div>
          {c && (
            <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.7)', zIndex: 1000, display: 'flex', alignItems: 'center', justifyContent: 'center' }} onClick={() => setC(false)}>
              <div style={{ background: '#1a1a2e', borderRadius: 16, padding: 24, width: '90%', maxWidth: 380, border: '1px solid rgba(255,255,255,0.1)' }} onClick={(e) => e.stopPropagation()}>
                <div style={{ fontSize: 16, fontWeight: 700, marginBottom: 10 }}>¿Cerrar sesión?</div>
                <div style={{ fontSize: 13, color: 'rgba(255,255,255,0.6)', marginBottom: 20 }}>Tendrás que iniciar sesión nuevamente.</div>
                <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                  <button className="perfil-modal-btn perfil-modal-btn-cancel" onClick={() => setC(false)}>Cancelar</button>
                  <button className="perfil-modal-btn perfil-modal-btn-danger" onClick={logout}>Salir</button>
                </div>
              </div>
            </div>
          )}
        </main>
      </div>
    </div>
  );
}