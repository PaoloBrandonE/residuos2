import { useEffect } from 'react';

/**
 * Toast — notificación de éxito/error reutilizable.
 * Misma estética glassmorphism del Dashboard Root.
 */
export interface ToastProps {
  mensaje: string;
  tipo: 'exito' | 'error';
  onCerrar: () => void;
  duracionMs?: number;
}

export default function Toast({
  mensaje,
  tipo,
  onCerrar,
  duracionMs = 3000,
}: ToastProps) {
  useEffect(() => {
    const timer = setTimeout(onCerrar, duracionMs);
    return () => clearTimeout(timer);
  }, [onCerrar, duracionMs]);

  return (
    <div className={`toast toast-${tipo}`} role="status">
      <span className="toast-icon">{tipo === 'exito' ? '✅' : '❌'}</span>
      <span className="toast-mensaje">{mensaje}</span>
      <button className="toast-cerrar" onClick={onCerrar} aria-label="Cerrar">
        ✕
      </button>
    </div>
  );
}