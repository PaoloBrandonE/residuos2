import { useState } from 'react';
import type { FormEvent } from 'react';
import { useNavigate } from 'react-router-dom';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import CustomTextField from '../../components/common/CustomTextField';
import CustomButton from '../../components/common/CustomButton';
import { useAuth } from '../../context/AuthContext';
import './auth.css';
import './registro.css';

/**
 * Pantalla de Registro — espejo de RegistroScreen (inline en login_screen.dart).
 * Mantiene el mismo flujo: nombre, apellidos, dirección, distrito, email,
 * contraseña, rol único (Ciudadano) y términos y condiciones.
 */

const ZONAS_REGISTRO = [
  { id: 1, nombre: 'Cusco' },
  { id: 2, nombre: 'Santiago' },
  { id: 3, nombre: 'Wanchaq' },
  { id: 4, nombre: 'San Sebastián' },
  { id: 5, nombre: 'San Jerónimo' },
  { id: 6, nombre: 'Saylla' },
];

interface ToastState {
  mensaje: string;
  color: string;
}

export default function RegistroScreen() {
  const navigate = useNavigate();
  const { registrar } = useAuth();

  const [nombre, setNombre] = useState('');
  const [primerApellido, setPrimerApellido] = useState('');
  const [segundoApellido, setSegundoApellido] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [rolSeleccionado] = useState('Ciudadano');
  const [idZonaSeleccionada, setIdZonaSeleccionada] = useState<number | null>(null);
  const [aceptaTerminos, setAceptaTerminos] = useState(false);
  const [cargando, setCargando] = useState(false);
  const [toast, setToast] = useState<ToastState | null>(null);

  const mostrarToast = (mensaje: string, color: string) => {
    setToast({ mensaje, color });
    window.setTimeout(() => setToast(null), 3000);
  };

  const getNombreCompleto = (): string => {
    const partes = [nombre.trim(), primerApellido.trim(), segundoApellido.trim()].filter(Boolean);
    return partes.join(' ').trim();
  };

  const registrarHandler = async (e: FormEvent) => {
    e.preventDefault();
    if (!aceptaTerminos) {
      mostrarToast('⚠️ Debes aceptar los términos y condiciones', '#F59E0B');
      return;
    }
    if (idZonaSeleccionada == null) {
      mostrarToast('⚠️ Selecciona tu distrito', '#F59E0B');
      return;
    }
    if (password !== confirmPassword) {
      mostrarToast('⚠️ Las contraseñas no coinciden', '#DC2626');
      return;
    }

    setCargando(true);
    try {
      const { usuario, error } = await registrar({
        nombre: nombre.trim(),
        primerApellido: primerApellido.trim(),
        segundoApellido: segundoApellido.trim(),
        nombreCompleto: getNombreCompleto(),
        email,
        password,
        rol: rolSeleccionado,
      });

      if (error != null) {
        mostrarToast(`❌ ${error}`, '#DC2626');
      } else if (usuario != null) {
        mostrarToast('✅ ¡Registro exitoso! Bienvenido/a', '#16A34A');
        window.setTimeout(() => navigate('/home'), 800);
      } else {
        mostrarToast('❌ Error al registrar. Intenta de nuevo.', '#DC2626');
      }
    } finally {
      setCargando(false);
    }
  };

  const irALogin = () => navigate('/login');

  return (
    <div className="auth-screen">
      <AnimatedBackground />
      <div className="auth-content">
        <div className="auth-fade">
          {/* AppBar del registro */}
          <header className="auth-header-movil" style={{ justifyContent: 'flex-start', gap: 8 }}>
            <button
              className="auth-menu-btn"
              onClick={irALogin}
              aria-label="Volver"
              style={{ fontSize: 20, padding: 4 }}
            >
              ←
            </button>
            <span className="auth-logo-title" style={{ fontSize: 20, letterSpacing: 2 }}>
              Crear cuenta
            </span>
          </header>

          {/* Formulario */}
          <div className="auth-slide" style={{ padding: '20px 20px 0' }}>
            <form onSubmit={registrarHandler} noValidate>
              <div style={{ textAlign: 'center', marginBottom: 16 }}>
                <div
                  className="auth-form-logo"
                  style={{ width: 56, height: 56, margin: '0 auto 16px', fontSize: 30 }}
                >
                  👤
                </div>
                <h2 className="auth-form-title" style={{ fontSize: 22 }}>
                  Únete a Cusco Limpio
                </h2>
                <p className="auth-form-subtitle">
                  Crea tu cuenta y forma parte del cambio
                </p>
              </div>

              <CustomTextField
                label="Nombre"
                hintText="Ej: María"
                prefixIcon={<span>👤</span>}
                value={nombre}
                onChange={(e) => setNombre(e.target.value)}
              />
              <div className="auth-field-space">
                <CustomTextField
                  label="Primer Apellido"
                  hintText="Ej: Quispe"
                  prefixIcon={<span>👪</span>}
                  value={primerApellido}
                  onChange={(e) => setPrimerApellido(e.target.value)}
                />
              </div>
              <div className="auth-field-space">
                <CustomTextField
                  label="Segundo Apellido"
                  hintText="Ej: Huanca"
                  prefixIcon={<span>👪</span>}
                  value={segundoApellido}
                  onChange={(e) => setSegundoApellido(e.target.value)}
                />
              </div>

              {/* Distrito */}
              <div className="auth-field-space">
                <label className="field-label">Distrito</label>
                <select
                  className="auth-select"
                  value={idZonaSeleccionada ?? ''}
                  onChange={(e) => setIdZonaSeleccionada(e.target.value ? Number(e.target.value) : null)}
                >
                  <option value="">Selecciona tu distrito</option>
                  {ZONAS_REGISTRO.map((z) => (
                    <option key={z.id} value={z.id}>
                      {z.nombre}
                    </option>
                  ))}
                </select>
              </div>

              <div className="auth-field-space">
                <CustomTextField
                  label="Correo electrónico"
                  hintText="usuario@example.invalid"
                  prefixIcon={<span>✉️</span>}
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                />
              </div>

              <div className="auth-field-space">
                <CustomTextField
                  label="Contraseña"
                  hintText="Mínimo 6 caracteres"
                  prefixIcon={<span>🔒</span>}
                  esPassword
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                />
              </div>

              <div className="auth-field-space">
                <CustomTextField
                  label="Confirmar contraseña"
                  hintText="Repita su contraseña"
                  prefixIcon={<span>🔄</span>}
                  esPassword
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                />
              </div>

              {/* Selector de rol — solo Ciudadano (como en Flutter) */}
              <div className="auth-field-space">
                <label className="field-label">Tipo de cuenta</label>
                <div
                  className="auth-rol-chip"
                  style={{
                    background: 'rgba(147, 51, 234, 0.2)',
                    border: '1.5px solid rgba(147, 51, 234, 0.7)',
                  }}
                >
                  <span>🏙️</span> Ciudadano
                </div>
              </div>

              {/* Términos y condiciones */}
              <div className="auth-field-space">
                <label className="auth-checkbox-label" style={{ fontSize: 12 }}>
                  <input
                    type="checkbox"
                    checked={aceptaTerminos}
                    onChange={(e) => setAceptaTerminos(e.target.checked)}
                  />
                  <span>
                    Acepto los <strong style={{ color: '#B06EF5' }}>Términos y Condiciones</strong> y la
                    Política de Privacidad de Cusco Limpio.
                  </span>
                </label>
              </div>

              <div className="auth-btn-space">
                <CustomButton texto="REGISTRARSE" cargando={cargando} type="submit" />
              </div>

              <div style={{ textAlign: 'center', marginTop: 16 }}>
                <button type="button" className="auth-link-forgot" onClick={irALogin}>
                  ¿Ya tienes cuenta? <strong>Inicia sesión</strong>
                </button>
              </div>
            </form>
          </div>
        </div>
      </div>

      {toast && (
        <div className="auth-toast" style={{ background: toast.color }}>
          {toast.mensaje}
        </div>
      )}
    </div>
  );
}