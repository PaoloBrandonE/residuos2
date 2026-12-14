import axios from 'axios';
import type { AxiosRequestConfig, AxiosResponse } from 'axios';
import { apiUri } from '../config/apiConfig';

/**
 * Cliente HTTP centralizado para todas las peticiones a la API.
 * Espejo de lib/services/api_client.dart — Flutter.
 */

const TOKEN_KEY = 'auth_token';
let token: string | null = null;

/** Obtiene el token almacenado */
export function getToken(): string | null {
  if (token != null) return token;
  token = localStorage.getItem(TOKEN_KEY);
  return token;
}

/** Guarda el token */
export function setToken(newToken: string): void {
  token = newToken;
  localStorage.setItem(TOKEN_KEY, newToken);
}

/** Limpia el token (logout) */
export function clearToken(): void {
  token = null;
  localStorage.removeItem(TOKEN_KEY);
}

/** Headers por defecto */
function getHeaders(includeAuth: boolean): Record<string, string> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  if (includeAuth) {
    const t = getToken();
    if (t != null) headers['Authorization'] = `Bearer ${t}`;
  }
  return headers;
}

/** Clase para envolver respuestas de API — espejo de ApiResponse (Flutter) */
export class ApiResponse<T = any> {
  readonly success: boolean;
  readonly data: T | null;
  readonly error: string | null;
  readonly code: string | null;
  readonly statusCode: number | null;

  private constructor(opts: {
    success: boolean;
    data?: T | null;
    error?: string | null;
    code?: string | null;
    statusCode?: number | null;
  }) {
    this.success = opts.success;
    this.data = opts.data ?? null;
    this.error = opts.error ?? null;
    this.code = opts.code ?? null;
    this.statusCode = opts.statusCode ?? null;
  }

  static success<T>(data: T): ApiResponse<T> {
    return new ApiResponse<T>({ success: true, data });
  }

  static error<T = any>(
    error: string,
    opts: { code?: string | null; statusCode?: number | null } = {}
  ): ApiResponse<T> {
    return new ApiResponse<T>({
      success: false,
      error,
      code: opts.code ?? null,
      statusCode: opts.statusCode ?? null,
    });
  }
}

/** Maneja la respuesta HTTP — espejo de _handleResponse (Flutter) */
function handleResponse<T>(response: AxiosResponse): ApiResponse<T> {
  const data = response.data;

  if (response.status >= 200 && response.status < 300) {
    return ApiResponse.success<T>((data?.data ?? data) as T);
  }
  if (response.status === 401) {
    clearToken();
    return ApiResponse.error<T>(data?.error?.message ?? 'No autorizado', {
      code: 'UNAUTHORIZED',
    });
  }
  if (response.status === 403) {
    return ApiResponse.error<T>(data?.error?.message ?? 'Acceso denegado', {
      code: 'FORBIDDEN',
    });
  }
  if (response.status === 404) {
    return ApiResponse.error<T>(data?.error?.message ?? 'Recurso no encontrado', {
      code: 'NOT_FOUND',
    });
  }
  return ApiResponse.error<T>(data?.error?.message ?? 'Error en la solicitud', {
    code: data?.error?.code,
    statusCode: response.status,
  });
}

function wrapError<T>(message: string): ApiResponse<T> {
  return ApiResponse.error<T>(message);
}

async function request<T>(
  method: 'GET' | 'POST' | 'PATCH' | 'PUT' | 'DELETE',
  path: string,
  options: {
    body?: Record<string, unknown>;
    requireAuth?: boolean;
    timeoutMs?: number;
  } = {}
): Promise<ApiResponse<T>> {
  const { body, requireAuth = false, timeoutMs = 30000 } = options;
  try {
    const config: AxiosRequestConfig = {
      method,
      url: apiUri(path),
      headers: getHeaders(requireAuth),
      timeout: timeoutMs,
    };
    if (body != null) config.data = body;

    const response = await axios.request<T>(config);
    return handleResponse<T>(response as AxiosResponse);
  } catch (e: any) {
    if (axios.isAxiosError(e) && e.response) {
      return handleResponse<T>(e.response as AxiosResponse);
    }
    return wrapError<T>(`Error en solicitud ${method}: ${e?.message ?? e}`);
  }
}

/** GET request */
export function apiGet<T = any>(
  path: string,
  options: { requireAuth?: boolean; queryParameters?: Record<string, string> } = {}
): Promise<ApiResponse<T>> {
  const { requireAuth = false, queryParameters } = options;
  const suffix = queryParameters
    ? '?' + new URLSearchParams(queryParameters).toString()
    : '';
  return request<T>('GET', path + suffix, { requireAuth });
}

/** POST request */
export function apiPost<T = any>(
  path: string,
  body: Record<string, unknown>,
  options: { requireAuth?: boolean } = {}
): Promise<ApiResponse<T>> {
  return request<T>('POST', path, { body, requireAuth: options.requireAuth });
}

/** PATCH request */
export function apiPatch<T = any>(
  path: string,
  body: Record<string, unknown>,
  options: { requireAuth?: boolean } = {}
): Promise<ApiResponse<T>> {
  return request<T>('PATCH', path, { body, requireAuth: options.requireAuth });
}

/** PUT request */
export function apiPut<T = any>(
  path: string,
  body: Record<string, unknown>,
  options: { requireAuth?: boolean } = {}
): Promise<ApiResponse<T>> {
  return request<T>('PUT', path, { body, requireAuth: options.requireAuth });
}

/** DELETE request */
export function apiDelete<T = any>(
  path: string,
  options: { requireAuth?: boolean } = {}
): Promise<ApiResponse<T>> {
  return request<T>('DELETE', path, { requireAuth: options.requireAuth });
}

/** POST multipart (subida de archivos) */
export async function postMultipart<T = any>(
  path: string,
  formData: FormData,
  options: { requireAuth?: boolean; timeoutMs?: number } = {}
): Promise<ApiResponse<T>> {
  const { requireAuth = false, timeoutMs = 60000 } = options;
  try {
    const headers: Record<string, string> = { Accept: 'application/json' };
    if (requireAuth) {
      const t = getToken();
      if (t != null) headers['Authorization'] = `Bearer ${t}`;
    }
    const response = await axios.post<T>(apiUri(path), formData, {
      headers,
      timeout: timeoutMs,
    });
    return handleResponse<T>(response);
  } catch (e: any) {
    if (axios.isAxiosError(e) && e.response) {
      return handleResponse<T>(e.response as AxiosResponse);
    }
    return wrapError<T>(`Error en solicitud Multipart: ${e?.message ?? e}`);
  }
}