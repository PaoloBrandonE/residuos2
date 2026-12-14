/**
 * URL base del backend Express.
 * Espejo de lib/config/api_config.dart — Flutter.
 * Para emuladores Android se usaba 10.0.2.2 / IP local; en web usa localhost.
 */
export const API_BASE_URL: string =
  import.meta.env.VITE_API_BASE_URL ?? 'http://localhost:8080';

export const apiUri = (path: string): string => `${API_BASE_URL}${path}`;