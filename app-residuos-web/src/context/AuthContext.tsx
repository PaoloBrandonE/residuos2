import { createContext, useContext, useState } from 'react';
import type { ReactNode } from 'react';
import type { PerfilUsuarioModel } from '../models/userModels';
import { authService } from '../services/authService';

interface AuthContextValue {
  usuario: PerfilUsuarioModel | null;
  cargando: boolean;
  iniciarSesion: (params: {
    email: string;
    password: string;
    recordarme?: boolean;
  }) => Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }>;
  registrar: (params: {
    nombre: string;
    primerApellido: string;
    segundoApellido: string;
    nombreCompleto: string;
    email: string;
    password: string;
    rol: string;
    direccion?: string;
    latitud?: number;
    longitud?: number;
  }) => Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }>;
  cerrarSesion: () => Promise<void>;
  actualizarUsuario: (u: PerfilUsuarioModel) => void;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [usuario, setUsuario] = useState<PerfilUsuarioModel | null>(() => authService.obtenerSesionActiva());
  const [cargando] = useState(false);

  const iniciarSesion = async (params: {
    email: string;
    password: string;
    recordarme?: boolean;
  }) => {
    const result = await authService.login(params);
    if (result.usuario) setUsuario(result.usuario);
    return result;
  };

  const registrar = async (params: {
    nombre: string;
    primerApellido: string;
    segundoApellido: string;
    nombreCompleto: string;
    email: string;
    password: string;
    rol: string;
    direccion?: string;
    latitud?: number;
    longitud?: number;
  }) => {
    const result = await authService.registrar(params);
    if (result.usuario) setUsuario(result.usuario);
    return result;
  };

  const cerrarSesion = async () => {
    await authService.logout();
    setUsuario(null);
  };

  const actualizarUsuario = (u: PerfilUsuarioModel) => setUsuario(u);

  return (
    <AuthContext.Provider value={{ usuario, cargando, iniciarSesion, registrar, cerrarSesion, actualizarUsuario }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth debe usarse dentro de un AuthProvider');
  }
  return ctx;
}