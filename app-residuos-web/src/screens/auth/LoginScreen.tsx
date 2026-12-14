import { useState } from 'react';
import type { FormEvent } from 'react';
import { useNavigate } from 'react-router-dom';
import AnimatedBackground from '../../components/common/AnimatedBackground';
import CustomTextField from '../../components/common/CustomTextField';
import CustomButton from '../../components/common/CustomButton';
import { useAuth } from '../../context/AuthContext';
import './auth.css';
import './login-layout.css';

const K_WEB_BREAKPOINT = 800;

interface Feature {
  icono: string;
  titulo: string;
  desc: string;
  color: string;
}

const FEATURES: Feature[] = [
  {
    icono: '🗺️',
    titulo: 'Monitoreo en tiempo real',
    desc: 'Seguimiento GPS de rutas de recolección',
    color: '#9333EA',
  },
  {
    icono: '👥',
    titulo: 'Participación ciudadana',
    desc: 'Reporta puntos críticos desde tu celular',
    color: '#0EA5E9',
  },
  {
    icono: '📊',
    titulo: 'Datos para la municipalidad',
    desc: 'Reportes y estadísticas en tiempo real',
    color: '#10B981',
  },
];

interface SeccionInfo {
  icono: string;
  titulo: string;
  color: string;
  contenido: string;
}

const SECCIONES_INFO: SeccionInfo[] = [
  {
    icono: 'ℹ️',
    titulo: 'Sobre Nosotros',
    color: '#9333EA',
    contenido:
      'Somos un equipo de la Universidad Nacional de San Antonio Abad del Cusco (UNSAAC) ' +
      'comprometidos con el desarrollo tecnológico de nuestra región. ' +
      'Esta plataforma nació como proyecto de investigación en 2026 con el objetivo de ' +
      'modernizar la gestión de residuos sólidos en la ciudad del Cusco, integrando ' +
      'tecnología, participación ciudadana y datos en tiempo real para apoyar a la ' +
      'Municipalidad Provincial del Cusco.',
  },
  {
    icono: '❓',
    titulo: 'Ayuda',
    color: '#0EA5E9',
    contenido:
      '¿Cómo usar la plataforma?\n\n' +
      '• Inicia sesión con tus credenciales o regístrate como nuevo usuario.\n' +
      '• En el Dashboard podrás ver el resumen general del sistema.\n' +
      '• Usa el módulo de Mapa para ver las rutas de recolección en tiempo real.\n' +
      '• Reporta puntos críticos de acumulación de basura desde el módulo Ciudadanos.\n' +
      '• Consulta estadísticas y reportes en el módulo de Reportes.\n\n' +
      'Para soporte técnico escríbenos a: usuario@example.invalid',
  },
  {
    icono: '🏛️',
    titulo: 'Historia de la Municipalidad',
    color: '#10B981',
    contenido:
      'La Municipalidad Provincial del Cusco fue fundada durante el período colonial, ' +
      'siendo una de las instituciones públicas más antiguas del Perú. ' +
      'A lo largo de los siglos ha sido la entidad encargada de administrar la "Ciudad Imperial", ' +
      'Patrimonio Cultural de la Humanidad desde 1983 según la UNESCO.\n\n' +
      'En materia de gestión ambiental, la municipalidad ha impulsado desde 2010 ' +
      'programas de segregación en la fuente, reciclaje y educación ambiental. ' +
      'Con Cusco Limpio, damos un paso más hacia una ciudad inteligente y sostenible.',
  },
];

interface ToastState {
  mensaje: string;
  color: string;
}

export default function LoginScreen() {
  const navigate = useNavigate();
  const { iniciarSesion } = useAuth();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [recordarme, setRecordarme] = useState(false);
  const [cargando, setCargando] = useState(false);
  const [errors, setErrors] = useState<{ email?: string; password?: string }>({});
  const [toast, setToast] = useState<ToastState | null>(null);
  const [menuAbierto, setMenuAbierto] = useState(false);
  const [innerWidth] = useState(() => window.innerWidth);

  const mostrarToast = (mensaje: string, color: string) => {
    setToast({ mensaje, color });
    window.setTimeout(() => setToast(null), 3000);
  };

  const iniciarSesionHandler = async (e: FormEvent) => {
    e.preventDefault();
    const nuevosErrores: { email?: string; password?: string } = {};
    if (email.trim().length === 0) nuevosErrores.email = 'Por favor ingresa tu usuario';
    if (password.trim().length === 0) nuevosErrores.password = 'Por favor ingresa tu contraseña';
    setErrors(nuevosErrores);
    if (Object.keys(nuevosErrores).length > 0) return;

    setCargando(true);
    try {
      const { usuario, error } = await iniciarSesion({ email, password, recordarme });
      if (error != null) {
        mostrarToast(`❌  ${error}`, '#DC2626');
      } else if (usuario != null) {
        mostrarToast('✅  Inicio de sesión exitoso', '#16A34A');
        // ── Redirección por rol (espejo de _AuthGateway en Flutter) ──
        // - Root                     → /root
        // - Administrador Municipal → /admin
        // - Ciudadano / otros       → /home
        let destinoInicial = '/home';
        if (usuario.rol === 'Root') {
          destinoInicial = '/root';
        } else if (usuario.rol === 'Administrador Municipalidad') {
          destinoInicial = '/admin';
        }
        window.setTimeout(() => navigate(destinoInicial), 700);
      } else {
        mostrarToast('❌  Usuario o contraseña incorrectos', '#DC2626');
      }
    } finally {
      setCargando(false);
    }
  };

  const abrirRegistro = () => navigate('/registro');

  return (
    <div className="auth-screen">
      <AnimatedBackground />
      <div className="auth-content">
        {innerWidth >= K_WEB_BREAKPOINT ? (
          <div className="auth-fade">
            <HeaderWeb onRegistro={abrirRegistro} />
            <div className="auth-body-web">
              <PanelInfo />
              <div className="auth-panel-separator" />
              <div className="auth-panel-login auth-slide">
                <FormularioLogin
                  esWeb
                  email={email}
                  password={password}
                  recordarme={recordarme}
                  cargando={cargando}
                  errors={errors}
                  onEmailChange={setEmail}
                  onPasswordChange={setPassword}
                  onRecordarmeChange={setRecordarme}
                  onIniciarSesion={iniciarSesionHandler}
                  onRegistro={abrirRegistro}
                  onOlvidaste={() =>
                    mostrarToast('📧 Se enviará un correo de recuperación', '#2563EB')
                  }
                />
              </div>
            </div>
            <FooterWeb />
          </div>
        ) : (
          <div className="auth-fade">
            <HeaderMovil onRegistro={abrirRegistro} onMenu={() => setMenuAbierto(true)} />
            <div className="auth-slide" style={{ padding: '28px 20px 0' }}>
              <FormularioLogin
                esWeb={false}
                email={email}
                password={password}
                recordarme={recordarme}
                cargando={cargando}
                errors={errors}
                onEmailChange={setEmail}
                onPasswordChange={setPassword}
                onRecordarmeChange={setRecordarme}
                onIniciarSesion={iniciarSesionHandler}
                onRegistro={abrirRegistro}
                onOlvidaste={() =>
                  mostrarToast('📧 Se enviará un correo de recuperación', '#2563EB')
                }
              />
            </div>
            <SeccionInferiorMovil />
            <FooterMovil />
          </div>
        )}
      </div>

      {toast && (
        <div className="auth-toast" style={{ background: toast.color }}>
          {toast.mensaje}
        </div>
      )}

      {menuAbierto && <MenuInfoSheet onClose={() => setMenuAbierto(false)} />}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// HEADER WEB
// ═══════════════════════════════════════════════════════════════
function HeaderWeb({ onRegistro }: { onRegistro: () => void }) {
  return (
    <header className="auth-header-web">
      <Logo />
      <span className="auth-nav-spacer" />
      {['Inicio', 'Acerca de', 'Servicios', 'Contacto'].map((txt) => (
        <button key={txt} className="auth-nav-link">
          {txt}
        </button>
      ))}
      <button className="auth-btn-registro-outline" onClick={onRegistro}>
        <span>👤</span> Registrarse
      </button>
    </header>
  );
}

function Logo() {
  return (
    <div className="auth-logo">
      <div className="auth-logo-badge">
        <div className="auth-logo-inner">♻️</div>
      </div>
      <span className="auth-logo-title">Cusco Limpio</span>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// PANEL INFO (web)
// ═══════════════════════════════════════════════════════════════
function PanelInfo() {
  return (
    <div className="auth-panel-info auth-slide">
      <span className="auth-badge">
        <span className="auth-badge-dot" />
        Plataforma activa · Cusco 2026
      </span>
      <h1 className="auth-hero-title">Gestión inteligente{'\n'}de residuos sólidos</h1>
      <div className="auth-hero-subtitle">Cusco, Perú</div>
      <p className="auth-hero-desc">
        Plataforma digital para la gestión de residuos sólidos. Monitoreo en tiempo real,
        participación ciudadana y datos para la municipalidad.
      </p>
      <div className="auth-feature-list">
        {FEATURES.map((f) => (
          <FeatureRow key={f.titulo} feature={f} />
        ))}
      </div>
      <div className="auth-stats-row">
        <Stat value="2,400+" label="Usuarios activos" />
        <Stat value="98%" label="Cobertura distrital" />
        <Stat value="24/7" label="Monitoreo continuo" />
      </div>
    </div>
  );
}

function FeatureRow({ feature }: { feature: Feature }) {
  return (
    <div className="auth-feature-row">
      <span
        className="auth-feature-icon"
        style={{
          background: `${feature.color}26`,
          border: `1px solid ${feature.color}4D`,
        }}
      >
        {feature.icono}
      </span>
      <div className="auth-feature-text">
        <span className="auth-feature-title">{feature.titulo}</span>
        <span className="auth-feature-desc">{feature.desc}</span>
      </div>
    </div>
  );
}

function Stat({ value, label }: { value: string; label: string }) {
  return (
    <div>
      <div className="auth-stat-value">{value}</div>
      <div className="auth-stat-label">{label}</div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// FOOTER WEB
// ═══════════════════════════════════════════════════════════════
function FooterWeb() {
  return (
    <footer className="auth-footer-web">
      <span className="auth-copyright">
        © 2026 UNSAAC · Gestión de Residuos Sólidos · Cusco, Perú
      </span>
      <div className="auth-social-row">
        <button className="auth-social-btn" style={{ borderColor: '#E1306C40' }}>
          📸 Instagram
        </button>
        <button className="auth-social-btn" style={{ borderColor: '#1877F240' }}>
          👍 Facebook
        </button>
        <button className="auth-social-btn" style={{ borderColor: '#1DA1F240' }}>
          🐦 Twitter/X
        </button>
      </div>
    </footer>
  );
}

// ═══════════════════════════════════════════════════════════════
// HEADER MÓVIL
// ═══════════════════════════════════════════════════════════════
function HeaderMovil({
  onRegistro,
  onMenu,
}: {
  onRegistro: () => void;
  onMenu: () => void;
}) {
  return (
    <header className="auth-header-movil">
      <span className="auth-logo-title">Cusco Limpio</span>
      <div className="auth-header-actions">
        <button
          className="auth-btn-registro-outline"
          onClick={onRegistro}
          style={{ fontSize: 11, padding: '7px 12px' }}
        >
          Registrarse
        </button>
        <button className="auth-menu-btn" onClick={onMenu} aria-label="Menú">
          ☰
        </button>
      </div>
    </header>
  );
}

// ═══════════════════════════════════════════════════════════════
// FORMULARIO LOGIN
// ═══════════════════════════════════════════════════════════════
interface FormularioLoginProps {
  esWeb: boolean;
  email: string;
  password: string;
  recordarme: boolean;
  cargando: boolean;
  errors: { email?: string; password?: string };
  onEmailChange: (v: string) => void;
  onPasswordChange: (v: string) => void;
  onRecordarmeChange: (v: boolean) => void;
  onIniciarSesion: (e: FormEvent) => void;
  onRegistro: () => void;
  onOlvidaste: () => void;
}

function FormularioLogin(props: FormularioLoginProps) {
  const {
    esWeb,
    email,
    password,
    recordarme,
    cargando,
    errors,
    onEmailChange,
    onPasswordChange,
    onRecordarmeChange,
    onIniciarSesion,
    onRegistro,
    onOlvidaste,
  } = props;

  return (
    <div className="auth-form-card" style={{ padding: esWeb ? 36 : 28 }}>
      <div className="auth-form-logo">♻️</div>
      <h2 className="auth-form-title" style={{ fontSize: esWeb ? 28 : 24 }}>
        Inicio de sesión
      </h2>
      <p className="auth-form-subtitle">Bienvenido de vuelta</p>
      <form onSubmit={onIniciarSesion} noValidate>
        <CustomTextField
          hintText="Usuario"
          prefixIcon={<span>👤</span>}
          type="email"
          value={email}
          onChange={(e) => onEmailChange(e.target.value)}
          error={errors.email}
        />
        <div className="auth-field-space">
          <CustomTextField
            hintText="Contraseña"
            prefixIcon={<span>🔒</span>}
            esPassword
            value={password}
            onChange={(e) => onPasswordChange(e.target.value)}
            error={errors.password}
          />
        </div>
        <div className="auth-row-between">
          <label className="auth-checkbox-label">
            <input
              type="checkbox"
              checked={recordarme}
              onChange={(e) => onRecordarmeChange(e.target.checked)}
            />
            Recordarme
          </label>
          <button type="button" className="auth-link-forgot" onClick={onOlvidaste}>
            ¿Olvidaste tu contraseña?
          </button>
        </div>
        <div className="auth-btn-space">
          <CustomButton texto="INICIAR" cargando={cargando} type="submit" />
        </div>
      </form>
      <button className="auth-btn-register-form" onClick={onRegistro}>
        <span>👤</span> ¿No tienes cuenta? Regístrate
      </button>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// SECCIÓN INFERIOR MÓVIL
// ═══════════════════════════════════════════════════════════════
function SeccionInferiorMovil() {
  return (
    <div className="auth-movil-info">
      <div className="auth-movil-info-icon">🌱</div>
      <div className="auth-movil-info-title">
        Cusco merece un futuro{'\n'}limpio y sostenible
      </div>
      <div className="auth-movil-info-desc">
        Plataforma digital para la gestión de residuos sólidos. Monitoreo en tiempo real,
        participación ciudadana y datos para la municipalidad.
      </div>
      <div className="auth-movil-stats">
        <div className="auth-movil-stat">
          <span className="auth-movil-stat-value">2.4K</span>
          <span className="auth-movil-stat-label">Usuarios</span>
        </div>
        <div className="auth-movil-divider-v" />
        <div className="auth-movil-stat">
          <span className="auth-movil-stat-value">98%</span>
          <span className="auth-movil-stat-label">Cobertura</span>
        </div>
        <div className="auth-movil-divider-v" />
        <div className="auth-movil-stat">
          <span className="auth-movil-stat-value">24/7</span>
          <span className="auth-movil-stat-label">Monitoreo</span>
        </div>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// FOOTER MÓVIL
// ═══════════════════════════════════════════════════════════════
function FooterMovil() {
  return (
    <footer className="auth-footer-movil">
      <div className="auth-footer-divider">
        <div className="auth-footer-line" />
        <span className="auth-footer-label">Síguenos</span>
        <div className="auth-footer-line" />
      </div>
      <div className="auth-social-row">
        <button className="auth-social-btn">📸</button>
        <button className="auth-social-btn">👍</button>
        <button className="auth-social-btn">🐦</button>
      </div>
      <span className="auth-copyright">© 2025 UNSAAC · Gestión de Residuos Sólidos</span>
    </footer>
  );
}

// ═══════════════════════════════════════════════════════════════
// MENÚ INFO (bottom sheet)
// ═══════════════════════════════════════════════════════════════
function MenuInfoSheet({ onClose }: { onClose: () => void }) {
  const [expandido, setExpandido] = useState<number | null>(null);

  return (
    <div className="auth-modal-overlay" onClick={onClose}>
      <div className="auth-modal-sheet" onClick={(e) => e.stopPropagation()}>
        <div className="auth-modal-handle" />
        <div className="auth-modal-header">
          <span className="auth-modal-title-icon">📖</span>
          <span className="auth-modal-title">Información</span>
          <button className="auth-modal-close" onClick={onClose} aria-label="Cerrar">
            ✕
          </button>
        </div>
        <div className="auth-modal-divider" />
        <div className="auth-modal-items">
          {SECCIONES_INFO.map((s, i) => {
            const abierto = expandido === i;
            return (
              <div key={s.titulo} className={`auth-modal-item ${abierto ? 'open' : ''}`}>
                <button
                  className="auth-modal-item-header"
                  onClick={() => setExpandido(abierto ? null : i)}
                >
                  <span
                    className="auth-modal-item-icon"
                    style={{
                      background: `${s.color}26`,
                      color: s.color,
                    }}
                  >
                    {s.icono}
                  </span>
                  <span className="auth-modal-item-title">{s.titulo}</span>
                  <span className={`auth-modal-item-caret ${abierto ? 'open' : ''}`}>
                    ▼
                  </span>
                </button>
                {abierto && <div className="auth-modal-item-body">{s.contenido}</div>}
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}