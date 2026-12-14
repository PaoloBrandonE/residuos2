import { useEffect, useRef, useState, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { authService } from '../../services/authService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import SelectorUbicacionMapa from './SelectorUbicacionMapa';
import './perfil.css';

/**
 * Módulo de Perfil del Ciudadano — rediseño completo.
 * Layout tipo dashboard panel: compacto, profesional, sin scroll excesivo.
 *
 * Endpoints:
 *  - GET    /api/auth/me            (visualización)
 *  - PATCH  /api/auth/me            (edición de perfil)
 *  - POST   /api/auth/me/avatar     (subida de avatar)
 *  - PATCH  /api/auth/me/password   (cambio de contraseña)
 *  - GET    /api/auth/me/export     (exportar datos)
 *  - DELETE /api/auth/me            (eliminar cuenta)
 */

interface ToastState {
  mensaje: string;
  color: string;
}

function formatoFecha(fechaStr?: string | null): string {
  if (!fechaStr) return '—';
  try {
    const f = new Date(fechaStr);
    if (Number.isNaN(f.getTime())) return '—';
    return f.toLocaleDateString('es-PE', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
    });
  } catch {
    return '—';
  }
}

function nombreZona(idZona?: number | null): string {
  const zonas: Record<number, string> = {
    1: 'Cusco',
    2: 'Santiago',
    3: 'Wanchaq',
    4: 'San Sebastián',
    5: 'San Jerónimo',
    6: 'Saylla',
  };
  return idZona != null ? (zonas[idZona] ?? `Zona ${idZona}`) : 'No asignado';
}

/** Coordenadas por defecto: Cusco, Perú */
const CUSCO_LAT = -13.53195;
const CUSCO_LNG = -71.96746;

export default function PerfilCiudadano() {
  const navigate = useNavigate();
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

  // ── Exportar / eliminar ──────────────────────────────────
  const [exportando, setExportando] = useState(false);
  const [modalEliminar, setModalEliminar] = useState(false);
  const [confirmacionTexto, setConfirmacionTexto] = useState('');
  const [eliminando, setEliminando] = useState(false);
  const [toast, setToast] = useState<ToastState | null>(null);

  // ── Ubicación con mapa ───────────────────────────────────
  const [mapaLat, setMapaLat] = useState<number>(CUSCO_LAT);
  const [mapaLng, setMapaLng] = useState<number>(CUSCO_LNG);
  const [editandoUbicacion, setEditandoUbicacion] = useState(false);
  const [guardandoUbicacion, setGuardandoUbicacion] = useState(false);

  // Centrar mapa inicial (geolocalización o Cusco)
  const [centroInicial, setCentroInicial] = useState<[number, number] | null>(null);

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

  // ── Abrir el mapa: solicitar geolocalización o Cusco ─────
  const abrirEditorUbicacion = useCallback(() => {
    // Intentar geolocalización
    if (navigator.geolocation) {
      navigator.geolocation.getCurrentPosition(
        (pos) => {
          setCentroInicial([pos.coords.latitude, pos.coords.longitude]);
          setEditandoUbicacion(true);
        },
        () => {
          // Fallback: Cusco
          setCentroInicial([CUSCO_LAT, CUSCO_LNG]);
          setEditandoUbicacion(true);
        },
        { timeout: 8000, enableHighAccuracy: true }
      );
    } else {
      setCentroInicial([CUSCO_LAT, CUSCO_LNG]);
      setEditandoUbicacion(true);
    }
  }, []);

  // Callback desde el mapa: el usuario selecciona una ubicación
  const handleUbicacionSeleccionada = useCallback((lat: number, lng: number) => {
    setMapaLat(lat);
    setMapaLng(lng);
  }, []);

  // ── Refrescar perfil ─────────────────────────────────────
  const refrescarPerfil = async () => {
    const { usuario: u, error } = await authService.obtenerPerfil();
    if (u) {
      actualizarUsuario(u);
      mostrarToast('✅ Perfil actualizado', '#16A34A');
    } else if (error) {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Guardar perfil ──────────────────────────────────────
  const guardarPerfil = async () => {
    if (nombre.trim().length < 2) {
      mostrarToast('⚠️ El nombre debe tener al menos 2 caracteres', '#F59E0B');
      return;
    }
    setGuardandoPerfil(true);
    const { usuario: u, error } = await authService.actualizarPerfil({
      nombre: nombre.trim(),
      primerApellido: primerApellido.trim(),
      segundoApellido: segundoApellido.trim(),
      telefono: telefono.trim(),
      direccion: direccion.trim(),
    });
    setGuardandoPerfil(false);

    if (u) {
      actualizarUsuario(u);
      setEditando(false);
      mostrarToast('✅ Perfil actualizado correctamente', '#16A34A');
    } else if (error) {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Avatar ──────────────────────────────────────────────
  const seleccionarAvatar = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      mostrarToast('❌ El archivo debe ser una imagen', '#DC2626');
      return;
    }
    if (file.size > 2 * 1024 * 1024) {
      mostrarToast('❌ La imagen no puede superar 2 MB', '#DC2626');
      return;
    }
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
    if (!archivoAvatar) {
      mostrarToast('⚠️ Selecciona una imagen primero', '#F59E0B');
      return;
    }
    setSubiendoAvatar(true);
    const error = await authService.actualizarFotoPerfil(archivoAvatar);
    setSubiendoAvatar(false);

    if (error == null) {
      const { usuario: u } = await authService.obtenerPerfil();
      if (u) actualizarUsuario(u);
      setArchivoAvatar(null);
      setAvatarPreview(null);
      if (fileInputRef.current) fileInputRef.current.value = '';
      mostrarToast('✅ Foto de perfil actualizada', '#16A34A');
    } else {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Cambio de contraseña ───────────────────────────────
  const cambiarPassword = async () => {
    if (passActual.length === 0) {
      mostrarToast('⚠️ Ingresa tu contraseña actual', '#F59E0B');
      return;
    }
    if (passNueva.length < 6) {
      mostrarToast('⚠️ La nueva contraseña debe tener mínimo 6 caracteres', '#F59E0B');
      return;
    }
    if (passNueva !== passConfirm) {
      mostrarToast('⚠️ Las contraseñas no coinciden', '#F59E0B');
      return;
    }
    setCambiandoPass(true);
    const error = await authService.cambiarPassword({
      passwordActual: passActual,
      passwordNueva: passNueva,
    });
    setCambiandoPass(false);

    if (error == null) {
      setPassActual('');
      setPassNueva('');
      setPassConfirm('');
      setMostrarCambioPass(false);
      mostrarToast('✅ Contraseña actualizada correctamente', '#16A34A');
    } else {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Exportar datos ──────────────────────────────────────
  const exportarDatos = async () => {
    setExportando(true);
    const { data, error } = await authService.exportarDatos();
    setExportando(false);

    if (data) {
      const blob = new Blob([JSON.stringify(data, null, 2)], {
        type: 'application/json',
      });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `mis_datos_${usuario?.email?.split('@')[0] ?? 'usuario'}.json`;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
      URL.revokeObjectURL(url);
      mostrarToast('✅ Datos exportados correctamente', '#16A34A');
    } else {
      mostrarToast(`❌ ${error ?? 'Error al exportar datos'}`, '#DC2626');
    }
  };

  // ── Eliminar cuenta ─────────────────────────────────────
  const eliminarCuenta = async () => {
    if (confirmacionTexto.trim() !== 'ELIMINAR') {
      mostrarToast('⚠️ Escribe "ELIMINAR" para confirmar', '#F59E0B');
      return;
    }
    setEliminando(true);
    const error = await authService.eliminarCuenta();
    setEliminando(false);

    if (error == null) {
      await cerrarSesion();
      navigate('/login');
    } else {
      setModalEliminar(false);
      setConfirmacionTexto('');
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Guardar ubicación (solo desde mapa) ─────────────────
  const guardarUbicacion = async () => {
    if (mapaLat == null || mapaLng == null) {
      mostrarToast('⚠️ Selecciona una ubicación en el mapa', '#F59E0B');
      return;
    }
    setGuardandoUbicacion(true);
    const error = await authService.actualizarUbicacion({
      latitud: mapaLat,
      longitud: mapaLng,
    });
    setGuardandoUbicacion(false);

    if (error == null) {
      setEditandoUbicacion(false);
      if (usuario) {
        actualizarUsuario({ ...usuario, latitud: mapaLat, longitud: mapaLng });
      }
      mostrarToast('✅ Ubicación actualizada correctamente', '#16A34A');
    } else {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  // ── Navegación ─────────────────────────────────────────
  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';
  const avatarUrl = usuario?.avatarUrl;
  const nombreCompleto = [usuario?.nombre, usuario?.primerApellido, usuario?.segundoApellido]
    .filter(Boolean)
    .join(' ');

  const tieneUbicacionGuardada = usuario?.latitud != null && usuario?.longitud != null;

  return (
    <div className="perfil-screen">
      <AnimatedBackground />
      <div className="perfil-content">
        {/* ── Sidebar compacto ───────────────────────── */}
        <aside className="perfil-sidebar">
          <div className="perfil-sidebar-user">
            <div className="perfil-avatar-sb">
              {avatarUrl ? <img src={avatarUrl} alt="Avatar" /> : <span>{inicial}</span>}
            </div>
            <div className="perfil-sidebar-info">
              <div className="perfil-sidebar-name">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="perfil-sidebar-role">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>

          <nav className="perfil-sidebar-nav">
            <button className="perfil-nav-item" onClick={() => navigate('/home')}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg>
              Inicio
            </button>
            <button className="perfil-nav-item active">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
              Mi Perfil
            </button>
          </nav>

          <button className="perfil-logout-btn" onClick={handleLogout}>
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>
            Cerrar sesión
          </button>
        </aside>

        {/* ── Main ────────────────────────────────────── */}
        <main className="perfil-main">
          {/* Header */}
          <div className="perfil-header">
            <div>
              <h1 className="perfil-title">Mi Perfil</h1>
              <p className="perfil-subtitle">Gestiona tu información personal y cuenta</p>
            </div>
            <div className="perfil-header-actions">
              <button className="perfil-btn-outline" onClick={refrescarPerfil}>
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polyline points="23 4 23 10 17 10"/><polyline points="1 20 1 14 7 14"/><path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15"/></svg>
                Refrescar
              </button>
            </div>
          </div>

          {/* ── Grid principal de 2 columnas ───────────── */}
          <div className="perfil-grid">
            {/* Columna izquierda: perfil + avatar */}
            <div className="perfil-col">
              {/* Tarjeta de perfil */}
              <div className="perfil-card">
                <div className="perfil-card-header-row">
                  <div className="perfil-avatar-lg">
                    {avatarPreview ? (
                      <img src={avatarPreview} alt="Preview" />
                    ) : avatarUrl ? (
                      <img src={avatarUrl} alt="Avatar" />
                    ) : (
                      <span>{inicial}</span>
                    )}
                  </div>
                  <div className="perfil-card-header-info">
                    <h2 className="perfil-card-name">{nombreCompleto || 'Usuario'}</h2>
                    <span className="perfil-card-mail">{usuario?.email ?? '—'}</span>
                    <span className="perfil-badge-rol">{usuario?.rol ?? 'Ciudadano'}</span>
                  </div>
                  <div className="perfil-avatar-upload">
                    <input
                      ref={fileInputRef}
                      type="file"
                      accept="image/*"
                      id="avatar-input"
                      className="perfil-file-input-hidden"
                      onChange={seleccionarAvatar}
                    />
                    <label htmlFor="avatar-input" className="perfil-btn-icon" title="Cambiar foto">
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

              {/* Datos del perfil */}
              <div className="perfil-card">
                <div className="perfil-card-title-row">
                  <h3>Información personal</h3>
                  <button className="perfil-btn-text" onClick={() => setEditando(!editando)}>
                    {editando ? 'Cancelar' : 'Editar'}
                  </button>
                </div>

                {editando ? (
                  <div className="perfil-form">
                    <div className="perfil-form-row">
                      <div className="perfil-field">
                        <label className="perfil-label">Nombre *</label>
                        <input className="perfil-input" placeholder="Tu nombre" value={nombre} onChange={(e) => setNombre(e.target.value)} />
                      </div>
                      <div className="perfil-field">
                        <label className="perfil-label">Primer apellido</label>
                        <input className="perfil-input" placeholder="Primer apellido" value={primerApellido} onChange={(e) => setPrimerApellido(e.target.value)} />
                      </div>
                    </div>
                    <div className="perfil-form-row">
                      <div className="perfil-field">
                        <label className="perfil-label">Segundo apellido</label>
                        <input className="perfil-input" placeholder="Segundo apellido" value={segundoApellido} onChange={(e) => setSegundoApellido(e.target.value)} />
                      </div>
                      <div className="perfil-field">
                        <label className="perfil-label">Teléfono</label>
                        <input className="perfil-input" placeholder="+51 999 888 777" value={telefono} onChange={(e) => setTelefono(e.target.value)} />
                      </div>
                    </div>
                    <div className="perfil-field">
                      <label className="perfil-label">Dirección</label>
                      <input className="perfil-input" placeholder="Av. Principal 123" value={direccion} onChange={(e) => setDireccion(e.target.value)} />
                    </div>
                    <button className="perfil-btn" onClick={guardarPerfil} disabled={guardandoPerfil}>
                      {guardandoPerfil ? 'Guardando…' : 'Guardar cambios'}
                    </button>
                  </div>
                ) : (
                  <div className="perfil-info-grid">
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Nombre completo</span>
                      <span className="perfil-info-value">{nombreCompleto || '—'}</span>
                    </div>
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Email</span>
                      <span className="perfil-info-value">{usuario?.email ?? '—'}</span>
                    </div>
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Teléfono</span>
                      <span className="perfil-info-value">{usuario?.telefono || '—'}</span>
                    </div>
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Dirección</span>
                      <span className="perfil-info-value">{usuario?.direccion || '—'}</span>
                    </div>
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Distrito</span>
                      <span className="perfil-info-value">{nombreZona(usuario?.idZona)}</span>
                    </div>
                    <div className="perfil-info-item">
                      <span className="perfil-info-label">Fecha de registro</span>
                      <span className="perfil-info-value">{formatoFecha(usuario?.fechaRegistro)}</span>
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Columna derecha: ubicación, seguridad, acciones */}
            <div className="perfil-col">
              {/* Ubicación con mapa Leaflet + OpenStreetMap */}
              <div className="perfil-card">
                <div className="perfil-card-title-row">
                  <h3>📍 Ubicación</h3>
                  {editandoUbicacion ? (
                    <button className="perfil-btn-text" onClick={() => setEditandoUbicacion(false)}>
                      Cancelar
                    </button>
                  ) : (
                    <button className="perfil-btn-text" onClick={abrirEditorUbicacion}>
                      {tieneUbicacionGuardada ? 'Cambiar' : 'Añadir'}
                    </button>
                  )}
                </div>

                {editandoUbicacion ? (
                  <div className="perfil-mapa-section">
                    <p className="perfil-mapa-hint">
                      Haz clic sobre el mapa para colocar el marcador, o arrástralo para ajustar tu ubicación.
                    </p>
                    {centroInicial && (
                      <div className="perfil-leaflet-wrapper">
                        <SelectorUbicacionMapa
                          lat={mapaLat}
                          lng={mapaLng}
                          centroInicial={centroInicial}
                          onUbicacionCambiada={handleUbicacionSeleccionada}
                        />
                      </div>
                    )}
                    <div className="perfil-coords-display">
                      <span>Lat: {mapaLat.toFixed(6)}</span>
                      <span>Lng: {mapaLng.toFixed(6)}</span>
                    </div>
                    <button
                      className="perfil-btn"
                      onClick={guardarUbicacion}
                      disabled={guardandoUbicacion}
                      style={{ marginTop: 10 }}
                    >
                      {guardandoUbicacion ? 'Guardando…' : 'Guardar ubicación'}
                    </button>
                  </div>
                ) : (
                  <div>
                    {tieneUbicacionGuardada ? (
                      <div className="perfil-leaflet-wrapper perfil-mapa-mini">
                        <SelectorUbicacionMapa
                          lat={mapaLat}
                          lng={mapaLng}
                          centroInicial={[mapaLat, mapaLng]}
                          soloLectura
                          onUbicacionCambiada={() => {}}
                        />
                      </div>
                    ) : (
                      <p className="perfil-info-value" style={{ color: 'rgba(255,255,255,0.4)', fontSize: 13 }}>
                        No has configurado tu ubicación.
                      </p>
                    )}
                    {tieneUbicacionGuardada && (
                      <div className="perfil-coords-display" style={{ marginTop: 8 }}>
                        <span>Lat: {mapaLat.toFixed(6)}</span>
                        <span>Lng: {mapaLng.toFixed(6)}</span>
                      </div>
                    )}
                  </div>
                )}
              </div>

              {/* Seguridad */}
              <div className="perfil-card">
                <div className="perfil-card-title-row">
                  <h3>🔒 Seguridad</h3>
                  <button className="perfil-btn-text" onClick={() => setMostrarCambioPass(!mostrarCambioPass)}>
                    {mostrarCambioPass ? 'Cancelar' : 'Cambiar'}
                  </button>
                </div>
                {mostrarCambioPass ? (
                  <div className="perfil-form">
                    <div className="perfil-field">
                      <label className="perfil-label">Contraseña actual</label>
                      <input className="perfil-input" type="password" placeholder="••••••••" value={passActual} onChange={(e) => setPassActual(e.target.value)} />
                    </div>
                    <div className="perfil-field">
                      <label className="perfil-label">Nueva contraseña (mín. 6 caracteres)</label>
                      <input className="perfil-input" type="password" placeholder="••••••••" value={passNueva} onChange={(e) => setPassNueva(e.target.value)} />
                    </div>
                    <div className="perfil-field">
                      <label className="perfil-label">Confirmar nueva contraseña</label>
                      <input className="perfil-input" type="password" placeholder="••••••••" value={passConfirm} onChange={(e) => setPassConfirm(e.target.value)} />
                    </div>
                    <button className="perfil-btn" onClick={cambiarPassword} disabled={cambiandoPass}>
                      {cambiandoPass ? 'Cambiando…' : 'Actualizar contraseña'}
                    </button>
                  </div>
                ) : (
                  <p className="perfil-info-value" style={{ color: 'rgba(255,255,255,0.4)', fontSize: 13 }}>
                    Cambia tu contraseña periódicamente para mantener tu cuenta segura.
                  </p>
                )}
              </div>

              {/* Acciones: exportar + eliminar */}
              <div className="perfil-card">
                <div className="perfil-card-title-row">
                  <h3>⚙️ Acciones de cuenta</h3>
                </div>
                <div className="perfil-acciones-row">
                  <button className="perfil-btn-outline" onClick={exportarDatos} disabled={exportando}>
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>
                    {exportando ? 'Exportando…' : 'Exportar mis datos'}
                  </button>
                  <button className="perfil-btn-danger-outline" onClick={() => setModalEliminar(true)}>
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>
                    Eliminar cuenta
                  </button>
                </div>
              </div>
            </div>
          </div>
        </main>
      </div>

      {/* Toast */}
      {toast && (
        <div className="perfil-toast" style={{ background: toast.color }}>
          {toast.mensaje}
        </div>
      )}

      {/* Modal eliminar cuenta */}
      {modalEliminar && (
        <div className="perfil-modal-overlay" onClick={() => { setModalEliminar(false); setConfirmacionTexto(''); }}>
          <div className="perfil-modal" onClick={(e) => e.stopPropagation()}>
            <div className="perfil-modal-title">🗑️ Eliminar cuenta</div>
            <div className="perfil-modal-desc">
              Esta acción es <strong>permanente e irreversible</strong>. Todos tus datos, reportes y notificaciones serán eliminados. Escribe <strong>ELIMINAR</strong> para confirmar.
            </div>
            <input
              className="perfil-input"
              placeholder="Escribe ELIMINAR"
              value={confirmacionTexto}
              onChange={(e) => setConfirmacionTexto(e.target.value)}
              autoFocus
            />
            <div className="perfil-modal-actions">
              <button
                className="perfil-btn-outline"
                onClick={() => { setModalEliminar(false); setConfirmacionTexto(''); }}
              >
                Cancelar
              </button>
              <button
                className="perfil-btn-danger"
                onClick={eliminarCuenta}
                disabled={eliminando || confirmacionTexto.trim() !== 'ELIMINAR'}
              >
                {eliminando ? 'Eliminando…' : 'Eliminar definitivamente'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}