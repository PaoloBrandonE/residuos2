import { useEffect, useState } from 'react';
import { ajustesService } from '../../services/ajustesService';
import type { Prefs } from '../../services/ajustesService';
import AdminLayout from '../../layouts/AdminLayout';
import AdminHeader from '../../components/admin/AdminHeader';
import '../../screens/dashboard/dashboard.css';

const IDIOMAS = ['Español', 'Inglés'];

function TarjetaToggle({
  titulo,
  descripcion,
  activo,
  onChange,
}: {
  titulo: string;
  descripcion: string;
  activo: boolean;
  onChange: (v: boolean) => void;
}) {
  return (
    <div
      style={{
        padding: 16,
        background: 'rgba(255,255,255,0.05)',
        borderRadius: 16,
        border: '1px solid rgba(255,255,255,0.08)',
        marginBottom: 12,
        display: 'flex',
        alignItems: 'center',
        gap: 14,
      }}
    >
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 14, fontWeight: 700, color: '#fff' }}>{titulo}</div>
        <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginTop: 2 }}>{descripcion}</div>
      </div>
      <button
        onClick={() => onChange(!activo)}
        style={{
          width: 48,
          height: 26,
          borderRadius: 13,
          border: 'none',
          cursor: 'pointer',
          background: activo ? '#0EA5E9' : 'rgba(255,255,255,0.15)',
          position: 'relative',
          transition: 'background 0.2s',
        }}
        title={activo ? 'Activo' : 'Inactivo'}
      >
        <span
          style={{
            position: 'absolute',
            top: 3,
            left: activo ? 25 : 3,
            width: 20,
            height: 20,
            borderRadius: '50%',
            background: '#fff',
            transition: 'left 0.2s',
          }}
        />
      </button>
    </div>
  );
}

export default function AdminAjustesPage() {
  const [prefs, setPrefs] = useState<Prefs>(ajustesService.cargar());

  useEffect(() => {
    // Aplicar tamaño de texto global
    document.documentElement.style.fontSize = `${prefs.tamano * 16}px`;
  }, [prefs.tamano]);

  const actualizar = (patch: Partial<Prefs>) => {
    const nueva = { ...prefs, ...patch };
    setPrefs(nueva);
    if (patch.push !== undefined) ajustesService.setPush(patch.push);
    if (patch.email !== undefined) ajustesService.setEmail(patch.email);
    if (patch.sonido !== undefined) ajustesService.setSonido(patch.sonido);
    if (patch.tamano !== undefined) ajustesService.setTamano(patch.tamano);
    if (patch.idioma !== undefined) ajustesService.setIdioma(patch.idioma);
  };

  return (
    <AdminLayout activo="/admin/ajustes">
      <AdminHeader titulo="Ajustes" />

      <h2 style={{ fontSize: 15, fontWeight: 700, marginBottom: 12 }}>Preferencias de la aplicación</h2>

      <TarjetaToggle
        titulo="🔔 Notificaciones push"
        descripcion="Recibe alertas del sistema municipal directamente en este dispositivo."
        activo={prefs.push}
        onChange={(v) => actualizar({ push: v })}
      />
      <TarjetaToggle
        titulo="📧 Notificaciones por email"
        descripcion="Recibe un resumen de alertas e incidencias en tu correo electrónico."
        activo={prefs.email}
        onChange={(v) => actualizar({ email: v })}
      />
      <TarjetaToggle
        titulo="🔊 Sonido"
        descripcion="Reproduce un sonido al recibir notificaciones importantes."
        activo={prefs.sonido}
        onChange={(v) => actualizar({ sonido: v })}
      />

      <div
        style={{
          padding: 16,
          background: 'rgba(255,255,255,0.05)',
          borderRadius: 16,
          border: '1px solid rgba(255,255,255,0.08)',
          marginBottom: 12,
        }}
      >
        <div style={{ fontSize: 14, fontWeight: 700, color: '#fff' }}>🔠 Tamaño de texto</div>
        <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginTop: 2, marginBottom: 12 }}>
          Ajusta el tamaño de fuente de la aplicación.
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          {[0.85, 1, 1.15, 1.3].map((t) => (
            <button
              key={t}
              onClick={() => actualizar({ tamano: t })}
              style={{
                padding: '8px 14px',
                borderRadius: 10,
                border: prefs.tamano === t ? '1px solid #0EA5E9' : '1px solid rgba(255,255,255,0.15)',
                background: prefs.tamano === t ? 'rgba(14,165,233,0.2)' : 'rgba(255,255,255,0.06)',
                color: prefs.tamano === t ? '#38BDF8' : 'rgba(255,255,255,0.7)',
                fontSize: 12,
                fontWeight: 600,
                cursor: 'pointer',
                fontFamily: 'inherit',
              }}
            >
              {t === 0.85 ? 'Pequeño' : t === 1 ? 'Normal' : t === 1.15 ? 'Grande' : 'Muy grande'}
            </button>
          ))}
        </div>
      </div>

      <div
        style={{
          padding: 16,
          background: 'rgba(255,255,255,0.05)',
          borderRadius: 16,
          border: '1px solid rgba(255,255,255,0.08)',
          marginBottom: 12,
        }}
      >
        <div style={{ fontSize: 14, fontWeight: 700, color: '#fff' }}>🌐 Idioma</div>
        <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.5)', marginTop: 2, marginBottom: 12 }}>
          Selecciona el idioma de la interfaz.
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          {IDIOMAS.map((idioma) => (
            <button
              key={idioma}
              onClick={() => actualizar({ idioma })}
              style={{
                padding: '8px 16px',
                borderRadius: 10,
                border: prefs.idioma === idioma ? '1px solid #0EA5E9' : '1px solid rgba(255,255,255,0.15)',
                background: prefs.idioma === idioma ? 'rgba(14,165,233,0.2)' : 'rgba(255,255,255,0.06)',
                color: prefs.idioma === idioma ? '#38BDF8' : 'rgba(255,255,255,0.7)',
                fontSize: 12,
                fontWeight: 600,
                cursor: 'pointer',
                fontFamily: 'inherit',
              }}
            >
              {idioma}
            </button>
          ))}
        </div>
      </div>

      <p style={{ fontSize: 11, color: 'rgba(255,255,255,0.35)' }}>
        Preferencias guardadas localmente en este navegador.
      </p>
    </AdminLayout>
  );
}