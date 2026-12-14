import { useState } from 'react';
import type { InputHTMLAttributes, ReactNode } from 'react';
import './CustomTextField.css';

interface CustomTextFieldProps
  extends Omit<InputHTMLAttributes<HTMLInputElement>, 'prefix'> {
  label?: string;
  hintText?: string;
  prefixIcon?: ReactNode;
  esPassword?: boolean;
  error?: string | null;
}

/**
 * Campo de texto glassmorphism — espejo de CustomTextField (Flutter).
 * Mantiene las mismas props utilizadas en login_screen.dart:
 * hintText, prefixIcon, esPassword, validator (vía error).
 */
export default function CustomTextField({
  label,
  hintText,
  prefixIcon,
  esPassword = false,
  error,
  ...rest
}: CustomTextFieldProps) {
  const [showPassword, setShowPassword] = useState(false);
  const inputType = esPassword && !showPassword ? 'password' : rest.type ?? 'text';

  return (
    <div className={`custom-text-field ${error ? 'has-error' : ''}`}>
      {label && <label className="field-label">{label}</label>}
      <div className="field-wrapper">
        {prefixIcon && <span className="field-icon">{prefixIcon}</span>}
        <input
          {...rest}
          type={inputType}
          placeholder={hintText}
          className="field-input"
        />
        {esPassword && (
          <button
            type="button"
            className="field-toggle"
            onClick={() => setShowPassword((v) => !v)}
            aria-label={showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña'}
          >
            {showPassword ? '🙈' : '👁'}
          </button>
        )}
      </div>
      {error && <span className="field-error">{error}</span>}
    </div>
  );
}