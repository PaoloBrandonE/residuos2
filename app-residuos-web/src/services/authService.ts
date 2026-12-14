import { apiGet, apiPatch, apiPost, apiDelete, postMultipart, setToken, clearToken } from './apiClient';
import type { PerfilUsuarioModel } from '../models/userModels';
import { perfilUsuarioFromJson } from '../models/userModels';

/**
 * Servicio de autenticación — espejo de lib/services/auth_service.dart (Flutter).
 * Usa localStorage en lugar de SharedPreferences.
 */

// ── Claves de sesión (equivalentes a las de AuthService en Flutter) ──
export const SESION_KEYS = {
  isLoggedIn: 'is_logged_in',
  userEmail: 'user_email',
  userId: 'user_id',
  userRol: 'user_rol',
  userRolId: 'user_rol_id',
  userNombre: 'user_nombre',
  userPrimerApellido: 'user_primer_apellido',
  userSegundoApellido: 'user_segundo_apellido',
  userTelefono: 'user_telefono',
  userDireccion: 'user_direccion',
  userMunicipio: 'user_municipio',
  userFotoUrl: 'user_foto_url',
  userZona: 'user_id_zona',
  userLatitud: 'user_latitud',
  userLongitud: 'user_longitud',
  rememberMe: 'remember_me',
  savedEmail: 'saved_email',
} as const;

function getPrefs() {
  return window.localStorage;
}

class AuthService {
  /** Registra un nuevo usuario en el backend */
  async registrar(params: {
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
  }): Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }> {
    try {
      const body: Record<string, unknown> = {
        nombre: params.nombre.trim(),
        primer_apellido: params.primerApellido.trim(),
        segundo_apellido: params.segundoApellido.trim(),
        email: params.email.trim().toLowerCase(),
        password: params.password.trim(),
        rol: params.rol,
      };
      if (params.latitud != null) body['latitud'] = params.latitud;
      if (params.longitud != null) body['longitud'] = params.longitud;

      const response = await apiPost<Record<string, unknown>>('/api/auth/signup', body);

      if (response.success && response.data) {
        const data = response.data;
        const accessToken = data['accessToken'] as string | undefined;
        if (accessToken) setToken(accessToken);

        // Si el backend no devuelve nombre_completo, usamos el del usuario como respaldo.
        const userData: Record<string, any> = {
          ...((data['user'] ?? data) as Record<string, any>),
        };
        if (userData['nombre_completo'] == null) {
          userData['nombre_completo'] = params.nombreCompleto.trim();
        }

        const user = perfilUsuarioFromJson(userData);
        await this._guardarSesion(user, false);
        return { usuario: user, error: null };
      }
      return { usuario: null, error: response.error };
    } catch (e) {
      return { usuario: null, error: `Error al registrar: ${e}` };
    }
  }

  /** Login de usuario contra el backend */
  async login(params: {
    email: string;
    password: string;
    recordarme?: boolean;
  }): Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }> {
    try {
      const response = await apiPost<Record<string, unknown>>('/api/auth/login', {
        email: params.email.trim().toLowerCase(),
        password: params.password.trim(),
      });

      if (response.success && response.data) {
        const data = response.data;
        const accessToken = data['accessToken'] as string | undefined;
        if (accessToken) setToken(accessToken);

        const user = perfilUsuarioFromJson((data['user'] ?? data) as Record<string, any>);
        await this._guardarSesion(user, params.recordarme ?? false);
        return { usuario: user, error: null };
      }
      return { usuario: null, error: response.error ?? 'Error al iniciar sesión' };
    } catch (e) {
      return { usuario: null, error: `Error de conexión: ${e}` };
    }
  }

  /** Obtiene el perfil del usuario actual desde el backend */
  async obtenerPerfil(): Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/auth/me', { requireAuth: true });
      if (response.success && response.data) {
        const user = perfilUsuarioFromJson(response.data);
        await this._guardarSesion(user, false);
        return { usuario: user, error: null };
      }
      return { usuario: null, error: response.error };
    } catch (e) {
      return { usuario: null, error: `Error al obtener perfil: ${e}` };
    }
  }

  /** Actualiza el perfil del usuario en el backend */
  async actualizarPerfil(params: {
    nombre: string;
    primerApellido?: string;
    segundoApellido?: string;
    telefono?: string;
    direccion?: string;
  }): Promise<{ usuario: PerfilUsuarioModel | null; error: string | null }> {
    try {
      const body: Record<string, unknown> = { nombre: params.nombre.trim() };

      if (params.primerApellido && params.primerApellido.trim().length > 0) {
        body['primer_apellido'] = params.primerApellido.trim();
      }
      if (params.segundoApellido && params.segundoApellido.trim().length > 0) {
        body['segundo_apellido'] = params.segundoApellido.trim();
      }
      if (params.telefono && params.telefono.trim().length > 0) {
        body['telefono'] = params.telefono.trim();
      }
      if (params.direccion && params.direccion.trim().length > 0) {
        body['direccion'] = params.direccion.trim();
      }

      // Recalculamos nombre_completo como hace el Flutter
      const partes = [
        params.nombre.trim(),
        params.primerApellido?.trim(),
        params.segundoApellido?.trim(),
      ].filter(Boolean);
      const nombreCompletoNuevo = partes.join(' ').trim();
      body['nombre_completo'] = nombreCompletoNuevo;

      const response = await apiPatch<Record<string, any>>('/api/auth/me', body, {
        requireAuth: true,
      });
      if (response.success && response.data) {
        const userData = { ...response.data };
        if (userData['nombre_completo'] == null) {
          userData['nombre_completo'] = nombreCompletoNuevo;
        }
        const user = perfilUsuarioFromJson(userData);
        await this._guardarSesion(user, false);
        return { usuario: user, error: null };
      }
      return { usuario: null, error: response.error };
    } catch (e) {
      return { usuario: null, error: `Error al actualizar perfil: ${e}` };
    }
  }

  /** Actualiza solo la ubicación (latitud/longitud) del usuario */
  async actualizarUbicacion(params: {
    latitud: number;
    longitud: number;
  }): Promise<string | null> {
    try {
      const response = await apiPatch(
        '/api/auth/me',
        { latitud: params.latitud, longitud: params.longitud },
        { requireAuth: true }
      );
      if (response.success) {
        const prefs = getPrefs();
        prefs.setItem(SESION_KEYS.userLatitud, String(params.latitud));
        prefs.setItem(SESION_KEYS.userLongitud, String(params.longitud));
        return null;
      }
      return response.error;
    } catch (e) {
      return `Error al actualizar ubicación: ${e}`;
    }
  }

  /** Sube/actualiza la foto de perfil del usuario */
  async actualizarFotoPerfil(file: File): Promise<string | null> {
    try {
      const formData = new FormData();
      formData.append('avatar', file);
      const response = await postMultipart<Record<string, any>>(
        '/api/auth/me/avatar',
        formData,
        { requireAuth: true, timeoutMs: 60000 }
      );
      if (response.success && response.data?.avatarUrl) {
        const prefs = getPrefs();
        prefs.setItem(SESION_KEYS.userFotoUrl, response.data.avatarUrl);
        return null;
      }
      return response.error ?? 'Error al subir avatar';
    } catch (e) {
      return `Error al subir la foto de perfil: ${e}`;
    }
  }

  /** Cambia la contraseña del usuario */
  async cambiarPassword(params: {
    passwordActual: string;
    passwordNueva: string;
  }): Promise<string | null> {
    try {
      const response = await apiPatch(
        '/api/auth/me/password',
        {
          password_actual: params.passwordActual,
          password_nueva: params.passwordNueva,
        },
        { requireAuth: true }
      );

      return response.success ? null : response.error;
    } catch (e) {
      return `Error al cambiar contraseña: ${e}`;
    }
  }

  /** Elimina permanentemente la cuenta del usuario autenticado */
  async eliminarCuenta(): Promise<string | null> {
    try {
      const response = await apiDelete('/api/auth/me', { requireAuth: true });
      return response.success ? null : response.error ?? 'Error al eliminar cuenta';
    } catch (e) {
      return `Error al eliminar cuenta: ${e}`;
    }
  }

  /** Exporta los datos personales del usuario */
  async exportarDatos(): Promise<{ data: Record<string, any> | null; error: string | null }> {
    try {
      const response = await apiGet<Record<string, any>>('/api/auth/me/export', {
        requireAuth: true,
      });
      if (response.success) {
        return { data: response.data, error: null };
      }
      return { data: null, error: response.error ?? 'Error al exportar datos' };
    } catch (e) {
      return { data: null, error: `Error al exportar datos: ${e}` };
    }
  }

  /** Cierra la sesión */
  async logout(): Promise<void> {
    try {
      await apiPost('/api/auth/logout', {}, { requireAuth: true });
    } catch {
      // Ignorar errores de logout en backend
    }
    clearToken();
    const prefs = getPrefs();
    Object.values(SESION_KEYS).forEach((key) => prefs.removeItem(key));
  }

  /** Obtiene el email guardado para "recordarme" */
  cargarEmailGuardado(): string | null {
    const prefs = getPrefs();
    if (prefs.getItem(SESION_KEYS.rememberMe) === 'true') {
      return prefs.getItem(SESION_KEYS.savedEmail);
    }
    return null;
  }

  /** Obtiene el estado de "recordarme" */
  obtenerRecordarme(): boolean {
    const prefs = getPrefs();
    return prefs.getItem(SESION_KEYS.rememberMe) === 'true';
  }

  /** Obtiene la sesión activa del usuario (desde localStorage) */
  obtenerSesionActiva(): PerfilUsuarioModel | null {
    const prefs = getPrefs();
    if (prefs.getItem(SESION_KEYS.isLoggedIn) !== 'true') return null;

    const email = prefs.getItem(SESION_KEYS.userEmail) ?? '';
    if (email.length === 0) return null;

    const id = prefs.getItem(SESION_KEYS.userId) ?? '';
    const rol = prefs.getItem(SESION_KEYS.userRol) ?? '';
    const rolId = prefs.getItem(SESION_KEYS.userRolId);
    const nombre = prefs.getItem(SESION_KEYS.userNombre) ?? '';
    const primerApellido = prefs.getItem(SESION_KEYS.userPrimerApellido) ?? '';
    const segundoApellido = prefs.getItem(SESION_KEYS.userSegundoApellido) ?? '';
    const telefono = prefs.getItem(SESION_KEYS.userTelefono) ?? '';
    const direccion = prefs.getItem(SESION_KEYS.userDireccion) ?? '';
    const municipio = prefs.getItem(SESION_KEYS.userMunicipio) ?? '';
    const fotoUrl = prefs.getItem(SESION_KEYS.userFotoUrl) ?? '';
    const idZona = prefs.getItem(SESION_KEYS.userZona);
    const latitud = prefs.getItem(SESION_KEYS.userLatitud);
    const longitud = prefs.getItem(SESION_KEYS.userLongitud);

    return {
      id,
      nombre,
      email,
      rol,
      rolId: rolId != null ? Number(rolId) : undefined,
      primerApellido: primerApellido || undefined,
      segundoApellido: segundoApellido || undefined,
      telefono: telefono || undefined,
      direccion: direccion || undefined,
      municipio: municipio || undefined,
      avatarUrl: fotoUrl.length > 0 ? fotoUrl : undefined,
      idZona: idZona != null ? Number(idZona) : undefined,
      latitud: latitud != null ? Number(latitud) : undefined,
      longitud: longitud != null ? Number(longitud) : undefined,
      estado: true,
    };
  }

  /** Verifica si el usuario actual es admin */
  esUsuarioAdmin(): boolean {
    const user = this.obtenerSesionActiva();
    return user?.rol === 'Root' || user?.rol === 'Administrador Municipalidad';
  }

  /** Guarda la sesión del usuario localmente */
  private async _guardarSesion(user: PerfilUsuarioModel, recordarme: boolean): Promise<void> {
    const prefs = getPrefs();

    prefs.setItem(SESION_KEYS.isLoggedIn, 'true');
    prefs.setItem(SESION_KEYS.rememberMe, recordarme ? 'true' : 'false');
    prefs.setItem(SESION_KEYS.userEmail, user.email);

    if (user.id?.length > 0) prefs.setItem(SESION_KEYS.userId, user.id);

    prefs.setItem(SESION_KEYS.userRol, user.rol);
    if (user.rolId != null) prefs.setItem(SESION_KEYS.userRolId, String(user.rolId));
    prefs.setItem(SESION_KEYS.userNombre, user.nombre);
    prefs.setItem(SESION_KEYS.userPrimerApellido, user.primerApellido ?? '');
    prefs.setItem(SESION_KEYS.userSegundoApellido, user.segundoApellido ?? '');
    prefs.setItem(SESION_KEYS.userTelefono, user.telefono ?? '');
    prefs.setItem(SESION_KEYS.userDireccion, user.direccion ?? '');
    prefs.setItem(SESION_KEYS.userMunicipio, user.municipio ?? '');
    prefs.setItem(SESION_KEYS.userFotoUrl, user.avatarUrl ?? '');
    if (user.idZona != null) prefs.setItem(SESION_KEYS.userZona, String(user.idZona));
    if (user.latitud != null) prefs.setItem(SESION_KEYS.userLatitud, String(user.latitud));
    if (user.longitud != null) prefs.setItem(SESION_KEYS.userLongitud, String(user.longitud));

    if (recordarme) {
      prefs.setItem(SESION_KEYS.savedEmail, user.email);
    } else {
      prefs.removeItem(SESION_KEYS.savedEmail);
    }
  }
}

// Singleton equivalente a la instanciación directa en Flutter
export const authService = new AuthService();