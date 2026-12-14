import { useEffect, useRef, useState, useCallback } from 'react';
import { useAuth } from '../../context/AuthContext';
import { authService } from '../../services/authService';
import SelectorUbicacionMapa from '../../screens/perfil/SelectorUbicacionMapa';
import AdminLayout from '../../layouts/AdminLayout';
import '../../screens/perfil/perfil.css';

/**
 * Perfil del Rol Administrador Municipal — mismo diseño que PerfilCiudadano.
 * Layout 2-columnas: avatar + info personal | ubicación + seguridad + acciones.
 * Reutiliza SelectorUbicacionMapa (Leaflet + OpenStreetMap).
 *
 * Endpoints:
 *  - GET    /api/auth/me            (visualización)
 *  - PATCH  /api/auth/me            (edición de perfil)
 *  - POST   /api/auth/me/avatar     (subida de avatar)
 *  - PATCH  /api/auth/me/password   (cambio de contraseña)
 */

interface ToastState { mensaje: string; color: string }

function formatoFecha(fechaStr?: string | null): string {
  if (!fechaStr) return '—';
  try {
    const f = new Date(fechaStr);
    if (Number.isNaN(f.getTime())) return '—';
    return f.toLocaleDateString('es-PE', { day: '2-digit', month: '2-digit', year: 'numeric' });
  } catch { return '—'; }
}

function nombreZona(idZona?: number | null): string {
  const zonas: Record<number, string> = {
    1: 'Cusco', 2: 'Santiago', 3: 'Wanchaq', 4: 'San Sebastián', 5: 'San Jerónimo', 6: 'Saylla',
  };
  return idZona != null ? (zonas[idZona] ?? `Zona ${idZona}`) : 'No asignado';
}

const CUSCO_LAT = -13.53195;
const CUSCO_LNG = -71.96746;

export default function AdminPerfilPage() {
  const { usuario, actualizarUsuario, cerrarSesion } = useAuth();

  // ── Edición ──────────────────────────────────────────────
  const [editando, setEditando] = useState(false);
  const [nombre, setNombre] = useState('');
  const [primerApellido, setPrimerApellido] = useState('');
  const [segundoApellido, setSegundoApellido] = useState('');
  const [telefono, setTelefono] = useState('');
  const [direccion, setDireccion] = useState('');
  const [guardandoPerfil, setGuardandoPerfil] = useState(false);

  // ── Avatar ───────────────────────────────────────────────
  const [avatarPreview, setAvatarPreview] = useState<string | null>(null);
  const [archivoAvatar, setArchivoAvatar] = useState<File | null>(null);
  const [subiendoAvatar, setSubiendoAvatar] = useState(false);
  const fileInputRef = useRef<HTMLInputElement>(null);

  // ── Contraseña ───────────────────────────────────────────
  const [mostrarCambioPass, setMostrarCambioPass] = useState(false);
  const [passActual, setPassActual] = useState('');
  const [passNueva, setPassNueva] = useState('');
  const [passConfirm, setPassConfirm] = useState('');
  const [cambiandoPass, setCambiandoPass] = useState(false);

  // ── Ubicación con mapa ───────────────────────────────────
  const [mapaLat, setMapaLat] = useState<number>(CUSCO_LAT);
  const [mapaLng, setMapaLng] = useState<number>(CUSCO_LNG);
  const [editandoUbicacion, setEditandoUbicacion] = useState(false);
  const [guardandoUbicacion, setGuardandoUbicacion] = useState(false);
  const [centroInicial, setCentroInicial] = useState<[number, number] | null>(null);

  const [toast, setToast] = useState<ToastState | null>(null);

  // Cargar datos del usuario
  useEffect(() => {
    if (usuario) {
      setNombre(usuario.nombre ?? '');
      setPrimerApellido(usuario.primerApellido ?? '');
      setSegundoApellido(usuario.segundoApellido ?? '');
      setTelefono(usuario.telefono ?? '');
      setDireccion(usuario.direccion ?? '');
      const lat = usuario.latitud ?? CUSCO_LAT;
      const lng = usuario.longitud ?? CUSCO_LNG;
      setMapaLat(lat);
      setMapaLng(lng);
    }
  }, [usuario]);

  const mostrarToast = (mensaje: string, color: string) => {
    setToast({ mensaje, color });
    window.setTimeout(() => setToast(null), 3500);
  };

  // Abrir mapa con geolocalización o Cusco
  const abrirEditorUbicacion = useCallback(() => {
    if (navigator.geolocation) {
      navigator.geolocation.getCurrentPosition(
        (pos) => { setCentroInicial([pos.coords.latitude, pos.coords.longitude]); setEditandoUbicacion(true); },
        () => { setCentroInicial([CUSCO_LAT, CUSCO_LNG]); setEditandoUbicacion(true); },
        { timeout: 8000, enableHighAccuracy: true }
      );
    } else {
      setCentroInicial([CUSCO_LAT, CUSCO_LNG]);
      setEditandoUbicacion(true);
    }
  }, []);

  const handleUbicacionSeleccionada = useCallback((lat: number, lng: number) => {
    setMapaLat(lat);
    setMapaLng(lng);
  }, []);

  // ── Refrescar perfil ─────────────────────────────────────
  const refrescarPerfil = async () => {
    const { usuario: u, error } = await authService.obtenerPerfil();
    if (u) { actualizarUsuario(u); mostrarToast('✅ Perfil actualizado', '#16A34A'); }
    else if (error) { mostrarToast(`❌ ${error}`, '#DC2626'); }
  };

  // ── Guardar perfil ──────────────────────────────────────
  const guardarPerfil = async () => {
    if (nombre.trim().length < 2) { mostrarToast('⚠️ El nombre debe tener al menos 2 caracteres', '#F59E0B'); return; }
    setGuardandoPerfil(true);
    const { usuario: u, error } = await authService.actualizarPerfil({
      nombre: nombre.trim(), primerApellido: primerApellido.trim(), segundoApellido: segundoApellido.trim(),
      telefono: telefono.trim(), direccion: direccion.trim(),
    });
    setGuardandoPerfil(false);
    if (u) { actualizarUsuario(u); setEditando(false); mostrarToast('✅ Perfil actualizado', '#16A34A'); }
    else if (error) { mostrarToast(`❌ ${error}`, '#DC2626'); }
  };

  // ── Avatar ──────────────────────────────────────────────
  const seleccionarAvatar = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) { mostrarToast('❌ El archivo debe ser una imagen', '#DC2626'); return; }
    if (file.size > 2 * 1024 * 1024) { mostrarToast('❌ La imagen no puede superar 2 MB', '#DC2626'); return; }
    setArchivoAvatar(file);
    const reader = new FileReader();
    reader.onload = (ev) => {
      const img = new Image();
      img.onload = () => {
        const canvas = document.createElement('canvas');
        const escala = Math.min(1, 400 / Math.max(img.width, img.height));
        canvas.width = Math.round(img.width * escala);
        canvas.height = Math.round(img.height * escala);
        const ctx = canvas.getContext('2d');
        if (!ctx) return;
        ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
        setAvatarPreview(canvas.toDataURL('image/jpeg', 0.85));
      };
      img.src = ev.target?.result as string;
    };
    reader.readAsDataURL(file);
  };

  const subirAvatar = async () => {
    if (!archivoAvatar) { mostrarToast('⚠️ Selecciona una imagen primero', '#F59E0B'); return; }
    setSubiendoAvatar(true);
    const error = await authService.actualizarFotoPerfil(archivoAvatar);
    setSubiendoAvatar(false);
    if (error == null) {
      const { usuario: u } = await authService.obtenerPerfil();
      if (u) actualizarUsuario(u);
      setArchivoAvatar(null); setAvatarPreview(null);
      if (fileInputRef.current) fileInputRef.current.value = '';
      mostrarToast('✅ Foto de perfil actualizada', '#16A34A');
    } else { mostrarToast(`❌ ${error}`, '#DC2626'); }
  };

  // ── Cambio de contraseña ───────────────────────────────
  const cambiarPassword = async () => {
    if (passActual.length === 0) { mostrarToast('⚠️ Ingresa tu contraseña actual', '#F59E0B'); return; }
    if (passNueva.length < 6) { mostrarToast('⚠️ La nueva contraseña debe tener mínimo 6 caracteres', '#F59E0B'); return; }
    if (passNueva !== passConfirm) { mostrarToast('⚠️ Las contraseñas no coinciden', '#F59E0B'); return; }
    setCambiandoPass(true);
    const error = await authService.cambiarPassword({ passwordActual: passActual, passwordNueva: passNueva });
    setCambiandoPass(false);
    if (error == null) {
      setPassActual(''); setPassNueva(''); setPassConfirm(''); setMostrarCambioPass(false);
      mostrarToast('✅ Contraseña actualizada', '#16A34A');
    } else { mostrarToast(`❌ ${error}`, '#DC2626'); }
  };

  // ── Guardar ubicación ─────────────────────────────────
  const guardarUbicacion = async () => {
    if (mapaLat == null || mapaLng == null) { mostrarToast('⚠️ Selecciona una ubicación en el mapa', '#F59E0B'); return; }
    setGuardandoUbicacion(true);
    const error = await authService.actualizarUbicacion({ latitud: mapaLat, longitud: mapaLng });
    setGuardandoUbicacion(false);
    if (error == null) {
      setEditandoUbicacion(false);
      if (usuario) actualizarUsuario({ ...usuario, latitud: mapaLat, longitud: mapaLng });
      mostrarToast('✅ Ubicación actualizada', '#16A34A');
    } else { mostrarToast(`❌ ${error}`, '#DC2626'); }
  };

  const handleLogout = async () => { await cerrarSesion(); window.location.href = '/login'; };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';
  const avatarUrl = usuario?.avatarUrl;
  const nombreCompleto = [usuario?.nombre, usuario?.primerApellido, usuario?.segundoApellido].filter(Boolean).join(' ');
  const tieneUbicacion = usuario?.latitud != null && usuario?.longitud != null;

  return (
    <AdminLayout activo="/admin/perfil">
      <main className="perfil-main" style={{ padding: 0, maxHeight: 'none', overflow: 'visible' }}>
        {/* Header */}
        <div className="perfil-header">
          <div>
            <h1 className="perfil-title">Mi Perfil</h1>
            <p className="perfil-subtitle">Administrador Municipal — Gestiona tu información</p>
          </div>
          <div className="perfil-header-actions">
            <button className="perfil-btn-outline" onClick={refrescarPerfil}>
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polyline points="23 4 23 10 17 10"/><polyline points="1 20 1 14 7 14"/><path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15"/></svg>
              Refrescar
            </button>
          </div>
        </div>

        {/* Grid 2 columnas */}
        <div className="perfil-grid">
          {/* Columna izquierda */}
          <div className="perfil-col">
            {/* Avatar + nombre */}
            <div className="perfil-card">
              <div className="perfil-card-header-row">
                <div className="perfil-avatar-lg">
                  {avatarPreview ? <img src={avatarPreview} alt="Preview" /> : avatarUrl ? <img src={avatarUrl} alt="Avatar" /> : <span>{inicial}</span>}
                </div>
                <div className="perfil-card-header-info">
                  <h2 className="perfil-card-name">{nombreCompleto || 'Usuario'}</h2>
                  <span className="perfil-card-mail">{usuario?.email ?? '—'}</span>
                  <span className="perfil-badge-rol">{usuario?.rol ?? 'Administrador Municipalidad'}</span>
                </div>
                <div className="perfil-avatar-upload">
                  <input ref={fileInputRef} type="file" accept="image/*" id="admin-avatar-input" className="perfil-file-input-hidden" onChange={seleccionarAvatar} />
                  <label htmlFor="admin-avatar-input" className="perfil-btn-icon" title="Cambiar foto">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/></svg>
                  </label>
                  {archivoAvatar && (
                    <button className="perfil-btn-icon perfil-btn-icon-upload" onClick={subirAvatar} disabled={subiendoAvatar} title="Subir foto">
                      {subiendoAvatar ? '⏳' : '↑'}
                    </button>
                  )}
                </div>
              </div>
            </div>

            {/* Info personal */}
            <div className="perfil-card">
              <div className="perfil-card-title-row">
                <h3>Información personal</h3>
                <button className="perfil-btn-text" onClick={() => setEditando(!editando)}>{editando ? 'Cancelar' : 'Editar'}</button>
              </div>
              {editando ? (
                <div className="perfil-form">
                  <div className="perfil-form-row">
                    <div className="perfil-field"><label className="perfil-label">Nombre *</label><input className="perfil-input" placeholder="Tu nombre" value={nombre} onChange={(e) => setNombre(e.target.value)} /></div>
                    <div className="perfil-field"><label className="perfil-label">Primer apellido</label><input className="perfil-input" placeholder="Primer apellido" value={primerApellido} onChange={(e) => setPrimerApellido(e.target.value)} /></div>
                  </div>
                  <div className="perfil-form-row">
                    <div className="perfil-field"><label className="perfil-label">Segundo apellido</label><input className="perfil-input" placeholder="Segundo apellido" value={segundoApellido} onChange={(e) => setSegundoApellido(e.target.value)} /></div>
                    <div className="perfil-field"><label className="perfil-label">Teléfono</label><input className="perfil-input" placeholder="+51 999 888 777" value={telefono} onChange={(e) => setTelefono(e.target.value)} /></div>
                  </div>
                  <div className="perfil-field"><label className="perfil-label">Dirección</label><input className="perfil-input" placeholder="Av. Principal 123" value={direccion} onChange={(e) => setDireccion(e.target.value)} /></div>
                  <button className="perfil-btn" onClick={guardarPerfil} disabled={guardandoPerfil}>{guardandoPerfil ? 'Guardando…' : 'Guardar cambios'}</button>
                </div>
              ) : (
                <div className="perfil-info-grid">
                  <div className="perfil-info-item"><span className="perfil-info-label">Nombre completo</span><span className="perfil-info-value">{nombreCompleto || '—'}</span></div>
                  <div className="perfil-info-item"><span className="perfil-info-label">Email</span><span className="perfil-info-value">{usuario?.email ?? '—'}</span></div>
                  <div className="perfil-info-item"><span className="perfil-info-label">Teléfono</span><span className="perfil-info-value">{usuario?.telefono || '—'}</span></div>
                  <div className="perfil-info-item"><span className="perfil-info-label">Dirección</span><span className="perfil-info-value">{usuario?.direccion || '—'}</span></div>
                  <div className="perfil-info-item"><span className="perfil-info-label">Distrito</span><span className="perfil-info-value">{nombreZona(usuario?.idZona)}</span></div>
                  <div className="perfil-info-item"><span className="perfil-info-label">Fecha de registro</span><span className="perfil-info-value">{formatoFecha(usuario?.fechaRegistro)}</span></div>
                </div>
              )}
            </div>
          </div>

          {/* Columna derecha */}
          <div className="perfil-col">
            {/* Ubicación con Leaflet */}
            <div className="perfil-card">
              <div className="perfil-card-title-row">
                <h3>📍 Ubicación</h3>
                {editandoUbicacion ? (
                  <button className="perfil-btn-text" onClick={() => setEditandoUbicacion(false)}>Cancelar</button>
                ) : (
                  <button className="perfil-btn-text" onClick={abrirEditorUbicacion}>{tieneUbicacion ? 'Cambiar' : 'Añadir'}</button>
                )}
              </div>
              {editandoUbicacion ? (
                <div className="perfil-mapa-section">
                  <p className="perfil-mapa-hint">Haz clic sobre el mapa para colocar el marcador, o arrástralo para ajustar tu ubicación.</p>
                  {centroInicial && (
                    <div className="perfil-leaflet-wrapper">
                      <SelectorUbicacionMapa lat={mapaLat} lng={mapaLng} centroInicial={centroInicial} onUbicacionCambiada={handleUbicacionSeleccionada} />
                    </div>
                  )}
                  <div className="perfil-coords-display"><span>Lat: {mapaLat.toFixed(6)}</span><span>Lng: {mapaLng.toFixed(6)}</span></div>
                  <button className="perfil-btn" onClick={guardarUbicacion} disabled={guardandoUbicacion} style={{ marginTop: 10 }}>{guardandoUbicacion ? 'Guardando…' : 'Guardar ubicación'}</button>
                </div>
              ) : (
                <div>
                  {tieneUbicacion ? (
                    <>
                      <div className="perfil-leaflet-wrapper perfil-mapa-mini">
                        <SelectorUbicacionMapa lat={mapaLat} lng={mapaLng} centroInicial={[mapaLat, mapaLng]} soloLectura onUbicacionCambiada={() => {}} />
                      </div>
                      <div className="perfil-coords-display" style={{ marginTop: 8 }}><span>Lat: {mapaLat.toFixed(6)}</span><span>Lng: {mapaLng.toFixed(6)}</span></div>
                    </>
                  ) : (
                    <p className="perfil-info-value" style={{ color: 'rgba(255,255,255,0.4)', fontSize: 13 }}>No has configurado tu ubicación.</p>
                  )}
                </div>
              )}
            </div>

            {/* Seguridad */}
            <div className="perfil-card">
              <div className="perfil-card-title-row">
                <h3>🔒 Seguridad</h3>
                <button className="perfil-btn-text" onClick={() => setMostrarCambioPass(!mostrarCambioPass)}>{mostrarCambioPass ? 'Cancelar' : 'Cambiar'}</button>
              </div>
              {mostrarCambioPass ? (
                <div className="perfil-form">
                  <div className="perfil-field"><label className="perfil-label">Contraseña actual</label><input className="perfil-input" type="password" placeholder="••••••••" value={passActual} onChange={(e) => setPassActual(e.target.value)} /></div>
                  <div className="perfil-field"><label className="perfil-label">Nueva contraseña (mín. 6 caracteres)</label><input className="perfil-input" type="password" placeholder="••••••••" value={passNueva} onChange={(e) => setPassNueva(e.target.value)} /></div>
                  <div className="perfil-field"><label className="perfil-label">Confirmar nueva contraseña</label><input className="perfil-input" type="password" placeholder="••••••••" value={passConfirm} onChange={(e) => setPassConfirm(e.target.value)} /></div>
                  <button className="perfil-btn" onClick={cambiarPassword} disabled={cambiandoPass}>{cambiandoPass ? 'Cambiando…' : 'Actualizar contraseña'}</button>
                </div>
              ) : (
                <p className="perfil-info-value" style={{ color: 'rgba(255,255,255,0.4)', fontSize: 13 }}>Cambia tu contraseña periódicamente para mantener tu cuenta segura.</p>
              )}
            </div>

            {/* Cerrar sesión */}
            <div className="perfil-card">
              <div className="perfil-card-title-row"><h3>🚪 Sesión</h3></div>
              <p className="perfil-info-value" style={{ color: 'rgba(255,255,255,0.4)', fontSize: 13, marginBottom: 12 }}>Cierra tu sesión actual de forma segura.</p>
              <button className="perfil-btn-danger" onClick={handleLogout}>Cerrar sesión</button>
            </div>
          </div>
        </div>

        {/* Toast */}
        {toast && <div className="perfil-toast" style={{ background: toast.color }}>{toast.mensaje}</div>}
      </main>
    </AdminLayout>
  );
}