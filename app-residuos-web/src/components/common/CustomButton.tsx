import type { ButtonHTMLAttributes, ReactNode } from 'react';
import './CustomButton.css';

interface CustomButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  texto: string;
  cargando?: boolean;
  icono?: ReactNode;
}

/**
 * Botón con estado de carga — espejo de CustomButton (Flutter).
 * Props: texto, onPressed, cargando, icono.
 */
export default function CustomButton({
  texto,
  cargando = false,
  icono,
  disabled,
  ...rest
}: CustomButtonProps) {
  return (
    <button
      {...rest}
      disabled={disabled || cargando}
      className={`custom-button ${cargando ? 'is-loading' : ''}`}
    >
      {cargando ? (
        <span className="button-spinner" aria-hidden="true" />
      ) : (
        icono && <span className="button-icon">{icono}</span>
      )}
      <span className="button-text">{cargando ? 'Procesando...' : texto}</span>
    </button>
  );
}