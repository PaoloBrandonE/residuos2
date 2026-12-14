import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../context/AuthContext';
import { reporteService } from '../../services/reporteService';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import './nuevo_reporte.css';

/**
 * Módulo Nuevo Reporte del Ciudadano.
 * Consume POST /api/reportes (multipart/form-data, campo "foto").
 * Campos: titulo, descripcion, latitud, longitud, idZona, foto.
 */

interface Distrito {
  idZona: number;
  nombre: string;
}

interface ToastState {
  mensaje: string;
  color: string;
}

export default function NuevoReporte() {
  const navigate = useNavigate();
  const { usuario, cerrarSesion } = useAuth();

  // ── Campos del formulario ────────────────────────────────
  const [titulo, setTitulo] = useState('');
  const [descripcion, setDescripcion] = useState('');
  const [distritos, setDistritos] = useState<Distrito[]>([]);
  const [idZona, setIdZona] = useState<number | null>(null);
  const [latitud, setLatitud] = useState('');
  const [longitud, setLongitud] = useState('');
  const [foto, setFoto] = useState<File | null>(null);
  const [fotoPreview, setFotoPreview] = useState<string | null>(null);

  // ── Estados de UI ────────────────────────────────────────
  const [enviando, setEnviando] = useState(false);
  const [obteniendoUbicacion, setObteniendoUbicacion] = useState(false);
  const [errores, setErrores] = useState<{ [k: string]: string }>({});
  const [toast, setToast] = useState<ToastState | null>(null);

  useEffect(() => {
    // Cargar distritos desde GET /api/reportes/distritos
    reporteService.obtenerDistritos().then(({ distritos }) => {
      setDistritos(distritos);
    });
  }, []);

  const mostrarToast = (mensaje: string, color: string) => {
    setToast({ mensaje, color });
    window.setTimeout(() => setToast(null), 3500);
  };

  const validar = (): boolean => {
    const e: { [k: string]: string } = {};

    if (!titulo.trim()) {
      e.titulo = 'El título es obligatorio';
    } else if (titulo.trim().length < 3) {
      e.titulo = 'El título debe tener al menos 3 caracteres';
    }

    if (!descripcion.trim()) {
      e.descripcion = 'La descripción es obligatoria';
    } else if (descripcion.trim().length < 10) {
      e.descripcion = 'La descripción debe tener al menos 10 caracteres';
    }

    if (idZona == null) {
      e.distrito = 'Selecciona tu distrito';
    }

    const lat = parseFloat(latitud);
    const lng = parseFloat(longitud);
    if (!latitud.trim() || Number.isNaN(lat) || lat < -90 || lat > 90) {
      e.latitud = 'Latitud inválida';
    }
    if (!longitud.trim() || Number.isNaN(lng) || lng < -180 || lng > 180) {
      e.longitud = 'Longitud inválida';
    }

    if (!foto) {
      e.foto = 'Debes adjuntar una fotografía del incidente';
    } else if (!foto.type.startsWith('image/')) {
      e.foto = 'El archivo debe ser una imagen (JPG, PNG o WEBP)';
    } else if (foto.size > 5 * 1024 * 1024) {
      e.foto = 'La imagen no puede superar 5 MB';
    }

    setErrores(e);
    return Object.keys(e).length === 0;
  };

  const obtenerUbicacionGps = () => {
    if (!navigator.geolocation) {
      setErrores((prev) => ({ ...prev, ubicacion: 'Tu navegador no soporta geolocalización' }));
      return;
    }
    setObteniendoUbicacion(true);
    setErrores((prev) => {
      const p = { ...prev };
      delete p.ubicacion;
      return p;
    });
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        setLatitud(pos.coords.latitude.toFixed(6));
        setLongitud(pos.coords.longitude.toFixed(6));
        setObteniendoUbicacion(false);
        mostrarToast('✅ Ubicación obtenida del GPS', '#16A34A');
      },
      () => {
        setObteniendoUbicacion(false);
        setErrores((prev) => ({ ...prev, ubicacion: 'No se pudo obtener tu ubicación. Activa el GPS.' }));
      }
    );
  };

  const seleccionarFoto = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      setErrores((prev) => ({ ...prev, foto: 'El archivo debe ser una imagen (JPG, PNG o WEBP)' }));
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      setErrores((prev) => ({ ...prev, foto: 'La imagen no puede superar 5 MB' }));
      return;
    }
    setFoto(file);
    setErrores((prev) => {
      const p = { ...prev };
      delete p.foto;
      return p;
    });
    // Vista previa
    const reader = new FileReader();
    reader.onload = (ev) => setFotoPreview(ev.target?.result as string);
    reader.readAsDataURL(file);
  };

  const enviarReporte = async () => {
    if (!validar()) return;

    setEnviando(true);
    const result = await reporteService.crearReporte({
      titulo: titulo.trim(),
      descripcion: descripcion.trim(),
      latitud: parseFloat(latitud),
      longitud: parseFloat(longitud),
      idZona: idZona!,
      foto: foto!,
    });
    setEnviando(false);

    if (result.reporte) {
      mostrarToast('✅ Reporte enviado correctamente', '#16A34A');
      window.setTimeout(() => navigate('/home'), 1200);
    } else {
      const msg = result.error ?? 'Error desconocido al crear el reporte';
      mostrarToast(`❌ ${msg}`, '#DC2626');
    }
  };

  const handleLogout = async () => {
    await cerrarSesion();
    navigate('/login');
  };

  const inicial = usuario?.nombre ? usuario.nombre[0].toUpperCase() : 'U';

  return (
    <div className="nr-screen">
      <AnimatedBackground />
      <div className="nr-content">
        {/* ── Sidebar ─────────────────────────────────── */}
        <aside className="nr-sidebar">
          <div className="nr-sidebar-user">
            <div className="nr-avatar">
              {usuario?.avatarUrl ? (
                <img src={usuario.avatarUrl} alt="Avatar" />
              ) : (
                <span>{inicial}</span>
              )}
            </div>
            <div style={{ minWidth: 0 }}>
              <div className="nr-avatar-text">{usuario?.nombre ?? 'Usuario'}</div>
              <div className="nr-avatar-sub">{usuario?.rol ?? 'Ciudadano'}</div>
            </div>
          </div>

          <nav className="nr-sidebar-nav">
            <button className="nr-nav-item" onClick={() => navigate('/home')}>
              <span>🏠</span> Inicio
            </button>
            <button className="nr-nav-item active">
              <span>⚠️</span> Nuevo reporte
            </button>
            <button className="nr-nav-item" onClick={() => navigate('/perfil')}>
              <span>👤</span> Mi Perfil
            </button>
          </nav>

          <div className="nr-sidebar-footer">
            <button className="nr-logout-btn" onClick={handleLogout}>
              <span>🚪</span> Cerrar sesión
            </button>
          </div>
        </aside>

        {/* ── Main ────────────────────────────────────── */}
        <main className="nr-main">
          <div className="nr-topbar">
            <h1>Nuevo Reporte</h1>
          </div>

          <div className="nr-card">
            <div className="nr-card-title">Reportar un incidente</div>
            <div className="nr-card-sub">
              Describe el punto crítico de acumulación de residuos. La fotografía es obligatoria.
            </div>

            {/* Título */}
            <label className="nr-label">Título *</label>
            <input
              className={`nr-input ${errores.titulo ? 'error' : ''}`}
              placeholder="Ej: Acumulación de basura en la Av. Tullumayo"
              value={titulo}
              onChange={(e) => setTitulo(e.target.value)}
              maxLength={255}
            />
            {errores.titulo && <span className="nr-error-text">{errores.titulo}</span>}

            {/* Descripción */}
            <label className="nr-label">Descripción *</label>
            <textarea
              className={`nr-textarea ${errores.descripcion ? 'error' : ''}`}
              placeholder="Describe el problema (mínimo 10 caracteres)..."
              value={descripcion}
              onChange={(e) => setDescripcion(e.target.value)}
            />
            {errores.descripcion && <span className="nr-error-text">{errores.descripcion}</span>}

            {/* Distrito */}
            <label className="nr-label">Distrito *</label>
            <select
              className={`nr-select ${errores.distrito ? 'error' : ''}`}
              value={idZona ?? ''}
              onChange={(e) => setIdZona(e.target.value ? Number(e.target.value) : null)}
            >
              <option value="">Selecciona tu distrito</option>
              {distritos.map((d) => (
                <option key={d.idZona} value={d.idZona}>
                  {d.nombre}
                </option>
              ))}
            </select>
            {errores.distrito && <span className="nr-error-text">{errores.distrito}</span>}

            {/* Ubicación */}
            <label className="nr-label">Ubicación *</label>
            <div className="nr-ubicacion">
              <div className="nr-ubicacion-field">
                <input
                  className={`nr-input ${errores.latitud ? 'error' : ''}`}
                  placeholder="Latitud"
                  value={latitud}
                  onChange={(e) => setLatitud(e.target.value)}
                />
                {errores.latitud && <span className="nr-error-text">{errores.latitud}</span>}
              </div>
              <div className="nr-ubicacion-field">
                <input
                  className={`nr-input ${errores.longitud ? 'error' : ''}`}
                  placeholder="Longitud"
                  value={longitud}
                  onChange={(e) => setLongitud(e.target.value)}
                />
                {errores.longitud && <span className="nr-error-text">{errores.longitud}</span>}
              </div>
            </div>
            {errores.ubicacion && <span className="nr-error-text">{errores.ubicacion}</span>}
            <button
              className="nr-btn-gps"
              onClick={obtenerUbicacionGps}
              disabled={obteniendoUbicacion}
            >
              {obteniendoUbicacion ? 'Obteniendo ubicación…' : '📍 Usar mi ubicación actual'}
            </button>

            {/* Fotografía */}
            <label className="nr-label">Fotografía *</label>
            <div className="nr-foto-preview">
              {fotoPreview ? (
                <img src={fotoPreview} alt="Vista previa" />
              ) : (
                <div className="nr-foto-placeholder">
                  <div className="nr-foto-placeholder-icon">📷</div>
                  Vista previa de la foto
                </div>
              )}
            </div>
            <input
              type="file"
              accept="image/*"
              className="nr-file-input"
              onChange={seleccionarFoto}
            />
            {errores.foto && <span className="nr-error-text">{errores.foto}</span>}

            {/* Botón enviar */}
            <button className="nr-submit" onClick={enviarReporte} disabled={enviando}>
              {enviando ? 'Enviando reporte…' : 'ENVIAR REPORTE'}
            </button>
          </div>
        </main>
      </div>

      {toast && (
        <div className="nr-toast" style={{ background: toast.color }}>
          {toast.mensaje}
        </div>
      )}
    </div>
  );
}