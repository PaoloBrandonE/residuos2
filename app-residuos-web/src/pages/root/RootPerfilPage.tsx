import { useEffect, useRef, useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { authService } from '../../services/authService';
import { formatoFecha, nombreZona } from '../../utils/format';
import RootLayout from '../../layouts/RootLayout';
import '../../screens/perfil/perfil.css';

/**
 * Perfil del Rol Root — reutiliza diseño y endpoints del Perfil Ciudadano (web).
 * Endpoints:
 *  - GET    /api/auth/me
 *  - PATCH  /api/auth/me
 *  - PATCH  /api/auth/me/avatar (multipart)
 *  - PATCH  /api/users/:id/password
 *  - POST   /api/auth/logout
 * NO incluye: Exportar datos, Eliminar cuenta.
 */

interface ToastState { mensaje: string; color: string }

export default function RootPerfilPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const { usuario, actualizarUsuario, cerrarSesion } = useAuth();

  const [nombre, setNombre] = useState('');
  const [primerApellido, setPrimerApellido] = useState('');
  const [segundoApellido, setSegundoApellido] = useState('');
  const [telefono, setTelefono] = useState('');
  const [direccion, setDireccion] = useState('');
  const [guardandoPerfil, setGuardandoPerfil] = useState(false);

  const [avatarPreview, setAvatarPreview] = useState<string | null>(null);
  const [archivoAvatar, setArchivoAvatar] = useState<File | null>(null);
  const [subiendoAvatar, setSubiendoAvatar] = useState(false);
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [passActual, setPassActual] = useState('');
  const [passNueva, setPassNueva] = useState('');
  const [passConfirm, setPassConfirm] = useState('');
  const [cambiandoPass, setCambiandoPass] = useState(false);

  const [latitud, setLatitud] = useState('');
  const [longitud, setLongitud] = useState('');
  const [guardandoUbicacion, setGuardandoUbicacion] = useState(false);

  const [toast, setToast] = useState<ToastState | null>(null);

  useEffect(() => {
    if (usuario) {
      setNombre(usuario.nombre ?? '');
      setPrimerApellido(usuario.primerApellido ?? '');
      setSegundoApellido(usuario.segundoApellido ?? '');
      setTelefono(usuario.telefono ?? '');
      setDireccion(usuario.direccion ?? '');
      setLatitud(usuario.latitud != null ? String(usuario.latitud) : '');
      setLongitud(usuario.longitud != null ? String(usuario.longitud) : '');
    }
  }, [usuario]);

  const mostrarToast = (mensaje: string, color: string) => {
    setToast({ mensaje, color });
    window.setTimeout(() => setToast(null), 3000);
  };

  const refrescarPerfil = async () => {
    const { usuario: u, error } = await authService.obtenerPerfil();
    if (u) {
      actualizarUsuario(u);
      setLatitud(u.latitud != null ? String(u.latitud) : '');
      setLongitud(u.longitud != null ? String(u.longitud) : '');
      mostrarToast('✅ Perfil actualizado desde el servidor', '#16A34A');
    } else if (error) {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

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
      setNombre(u.nombre ?? '');
      setPrimerApellido(u.primerApellido ?? '');
      setSegundoApellido(u.segundoApellido ?? '');
      setTelefono(u.telefono ?? '');
      setDireccion(u.direccion ?? '');
      mostrarToast('✅ Perfil actualizado correctamente', '#16A34A');
    } else if (error) {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  const seleccionarAvatar = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      mostrarToast('❌ El archivo debe ser una imagen', '#DC2626');
      return;
    }
    setArchivoAvatar(file);
    const reader = new FileReader();
    reader.onload = (ev) => {
      const img = new Image();
      img.onload = () => {
        const canvas = document.createElement('canvas');
        const escala = Math.min(1, 1200 / img.width);
        canvas.width = Math.round(img.width * escala);
        canvas.height = Math.round(img.height * escala);
        const ctx = canvas.getContext('2d');
        if (!ctx) return;
        ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
        const esGrandePng = file.type === 'image/png' && file.size > 500 * 1024;
        setAvatarPreview(canvas.toDataURL(esGrandePng ? 'image/jpeg' : file.type, 0.7));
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

  const cambiarPassword = async () => {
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
      mostrarToast('✅ Contraseña actualizada correctamente', '#16A34A');
    } else {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  const guardarUbicacion = async () => {
    const lat = Number(latitud);
    const lng = Number(longitud);
    if (latitud.trim() === '' || longitud.trim() === '') {
      mostrarToast('⚠️ Ingresa latitud y longitud', '#F59E0B');
      return;
    }
    if (Number.isNaN(lat) || Number.isNaN(lng)) {
      mostrarToast('⚠️ Latitud y longitud deben ser números', '#F59E0B');
      return;
    }
    if (lat < -90 || lat > 90) {
      mostrarToast('⚠️ La latitud debe estar entre -90 y 90', '#F59E0B');
      return;
    }
    if (lng < -180 || lng > 180) {
      mostrarToast('⚠️ La longitud debe estar entre -180 y 180', '#F59E0B');
      return;
    }
    setGuardandoUbicacion(true);
    const error = await authService.actualizarUbicacion({ latitud: lat, longitud: lng });
    setGuardandoUbicacion(false);
    if (error == null) {
      const { usuario: u } = await authService.obtenerPerfil();
      if (u) actualizarUsuario(u);
      mostrarToast('✅ Ubicación actualizada correctamente', '#16A34A');
    } else {
      mostrarToast(`❌ ${error}`, '#DC2626');
    }
  };

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';
  const avatarUrl = usuario?.avatarUrl;
  const rutaActiva = location.pathname;
  const nombreCompleto = [usuario?.nombre, usuario?.primerApellido, usuario?.segundoApellido]
    .filter(Boolean)
    .join(' ') || 'Usuario';

  return (
    <RootLayout activo={rutaActiva}>
      <div className="perfil-topbar">
        <h1>Mi Perfil</h1>
        <button className="perfil-btn" style={{ width: 'auto', padding: '8px 16px' }} onClick={refrescarPerfil}>
          🔄 Refrescar
        </button>
      </div>

      <div className="perfil-card-header">
        <div className="perfil-avatar-grande">
          {avatarUrl ? <img src={avatarUrl} alt="Avatar" /> : <span>{inicial}</span>}
        </div>
        <div>
          <div className="perfil-card-nombre">{nombreCompleto}</div>
          <div className="perfil-card-email">{usuario?.email ?? ''}</div>
          <span className="perfil-card-rol">{usuario?.rol ?? 'Root'}</span>
        </div>
      </div>

      <div className="perfil-datos-grid">
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Nombre completo</div>
          <div className="perfil-dato-value">{nombreCompleto}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Email</div>
          <div className="perfil-dato-value">{usuario?.email ?? '—'}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Rol</div>
          <div className="perfil-dato-value">{usuario?.rol ?? '—'}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Teléfono</div>
          <div className="perfil-dato-value">{usuario?.telefono || '—'}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Dirección</div>
          <div className="perfil-dato-value">{usuario?.direccion || '—'}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Distrito</div>
          <div className="perfil-dato-value">{nombreZona(usuario?.idZona)}</div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Ubicación</div>
          <div className="perfil-dato-value">
            {usuario?.latitud != null && usuario?.longitud != null
              ? `${Number(usuario.latitud).toFixed(4)}, ${Number(usuario.longitud).toFixed(4)}`
              : 'No registrada'}
          </div>
        </div>
        <div className="perfil-dato-card">
          <div className="perfil-dato-label">Fecha de creación</div>
          <div className="perfil-dato-value">{formatoFecha(usuario?.fechaRegistro)}</div>
        </div>
      </div>

      <div className="perfil-acciones-grid">
        {/* Editar perfil */}
        <div className="perfil-accion-card">
          <div className="perfil-accion-title">✏️ Editar información</div>
          <input className="perfil-input" placeholder="Nombre (obligatorio)" value={nombre} onChange={(e) => setNombre(e.target.value)} />
          <input className="perfil-input" placeholder="Primer apellido" value={primerApellido} onChange={(e) => setPrimerApellido(e.target.value)} />
          <input className="perfil-input" placeholder="Segundo apellido" value={segundoApellido} onChange={(e) => setSegundoApellido(e.target.value)} />
          <input className="perfil-input" placeholder="Teléfono" value={telefono} onChange={(e) => setTelefono(e.target.value)} />
          <input className="perfil-input" placeholder="Dirección" value={direccion} onChange={(e) => setDireccion(e.target.value)} />
          <button className="perfil-btn" onClick={guardarPerfil} disabled={guardandoPerfil}>
            {guardandoPerfil ? 'Guardando…' : 'Guardar cambios'}
          </button>
        </div>

        {/* Avatar */}
        <div className="perfil-accion-card">
          <div className="perfil-accion-title">🖼️ Foto de perfil</div>
          <div className="perfil-avatar-preview">
            {avatarPreview ? <img src={avatarPreview} alt="Vista previa" /> : avatarUrl ? <img src={avatarUrl} alt="Avatar" /> : <span>{inicial}</span>}
          </div>
          <input ref={fileInputRef} type="file" accept="image/*" className="perfil-file-input" onChange={seleccionarAvatar} />
          <button className="perfil-btn" onClick={subirAvatar} disabled={subiendoAvatar || !archivoAvatar}>
            {subiendoAvatar ? 'Subiendo…' : 'Subir foto'}
          </button>
        </div>

        {/* Cambiar contraseña */}
        <div className="perfil-accion-card">
          <div className="perfil-accion-title">🔒 Cambiar contraseña</div>
          <input className="perfil-input" type="password" placeholder="Contraseña actual" value={passActual} onChange={(e) => setPassActual(e.target.value)} />
          <input className="perfil-input" type="password" placeholder="Nueva contraseña (mín. 6)" value={passNueva} onChange={(e) => setPassNueva(e.target.value)} />
          <input className="perfil-input" type="password" placeholder="Confirmar nueva contraseña" value={passConfirm} onChange={(e) => setPassConfirm(e.target.value)} />
          <button className="perfil-btn" onClick={cambiarPassword} disabled={cambiandoPass}>
            {cambiandoPass ? 'Cambiando…' : 'Cambiar contraseña'}
          </button>
        </div>

        {/* Editar ubicación */}
        <div className="perfil-accion-card">
          <div className="perfil-accion-title">📍 Editar ubicación</div>
          <p style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginBottom: 12 }}>
            Ingresa las coordenadas de tu ubicación. Latitud entre -90 y 90, longitud entre -180 y 180.
          </p>
          <input className="perfil-input" type="number" step="any" placeholder="Latitud (ej: -13.53195)" value={latitud} onChange={(e) => setLatitud(e.target.value)} />
          <input className="perfil-input" type="number" step="any" placeholder="Longitud (ej: -71.96746)" value={longitud} onChange={(e) => setLongitud(e.target.value)} />
          <button className="perfil-btn" onClick={guardarUbicacion} disabled={guardandoUbicacion}>
            {guardandoUbicacion ? 'Guardando…' : 'Guardar ubicación'}
          </button>
        </div>
      </div>

      {/* Logout */}
      <div className="perfil-peligro">
        <div className="perfil-peligro-title">🚪 Cerrar sesión</div>
        <div className="perfil-peligro-desc">
          Cierra tu sesión actual de forma segura. Deberás volver a iniciar sesión para acceder al sistema.
        </div>
        <button className="perfil-btn perfil-btn-danger" onClick={handleLogout}>
          Cerrar sesión
        </button>
      </div>

      {toast && (
        <div className="perfil-toast" style={{ background: toast.color }}>
          {toast.mensaje}
        </div>
      )}
    </RootLayout>
  );
}