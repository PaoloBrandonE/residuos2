import { getSupabase } from '../config/supabase.js';
import notificationService from './notification.service.js';

function notFoundError(message, code) {
  const err = new Error(message);
  err.code = code;
  err.statusCode = 404;
  err.isValidation = true;
  return err;
}

/**
 * Lista las notificaciones de un usuario, ordenadas por fecha descendente.
 * @param {string} userId - UUID del usuario autenticado.
 * @param {{ limit?: number, offset?: number }} options - Paginación opcional.
 * @returns {Promise<{ notificaciones: Array, total: number }>}
 */
export async function listNotificaciones(userId, { limit = 50, offset = 0 } = {}) {
  const supabase = getSupabase();

  const countQuery = supabase
    .from('notificaciones')
    .select('*', { count: 'exact', head: true })
    .eq('user_id', userId);

  const dataQuery = supabase
    .from('notificaciones')
    .select('*')
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .range(offset, offset + limit - 1);

  const [{ count }, { data, error }] = await Promise.all([countQuery, dataQuery]);

  if (error) throw error;

  return {
    notificaciones: data ?? [],
    total: count ?? 0,
  };
}

/**
 * Marca una notificación como leída.
 * @param {string} userId - UUID del usuario autenticado.
 * @param {number} notificacionId - ID de la notificación (int8).
 * @returns {Promise<object>} La notificación actualizada.
 */
export async function marcarLeida(userId, notificacionId) {
  const supabase = getSupabase();

  // Verificar que la notificación exista y pertenezca al usuario
  const { data: existing, error: queryError } = await supabase
    .from('notificaciones')
    .select('id_notificacion, leida')
    .eq('id_notificacion', notificacionId)
    .eq('user_id', userId)
    .maybeSingle();

  if (queryError) throw queryError;
  if (!existing) {
    throw notFoundError('La notificación no fue encontrada.', 'NOTIFICATION_NOT_FOUND');
  }

  if (existing.leida) {
    // Ya está marcada como leída, devolver sin cambios
    return existing;
  }

  const { data, error } = await supabase
    .from('notificaciones')
    .update({ leida: true })
    .eq('id_notificacion', notificacionId)
    .eq('user_id', userId)
    .select('*')
    .single();

  if (error) throw error;
  return data;
}

/**
 * Marca todas las notificaciones del usuario como leídas.
 * @param {string} userId - UUID del usuario autenticado.
 * @returns {Promise<{ updated: number }>} Cantidad de notificaciones actualizadas.
 */
export async function marcarTodasLeidas(userId) {
  const supabase = getSupabase();

  const { data, error } = await supabase
    .from('notificaciones')
    .update({ leida: true })
    .eq('user_id', userId)
    .eq('leida', false)
    .select('id_notificacion');

  if (error) throw error;

  return { updated: data?.length ?? 0 };
}

/**
 * Envía una notificación push de prueba al usuario autenticado.
 * Busca el FCM token activo en la tabla `dispositivos` y envía
 * mediante Firebase Admin SDK.
 *
 * @param {string} userId - UUID del usuario autenticado.
 * @returns {Promise<{ exito: boolean, error?: string, motivo?: string }>}
 */
export async function enviarNotificacionPrueba(userId) {
  const supabase = getSupabase();

  // 1) Buscar el FCM token activo del usuario
  const { data: dispositivo, error } = await supabase
    .from('dispositivos')
    .select('fcm_token')
    .eq('user_id', userId)
    .eq('activo', true)
    .maybeSingle();

  if (error) throw error;

  if (!dispositivo?.fcm_token) {
    return {
      exito: false,
      error: 'SIN_DEVICE',
      motivo: 'No se encontró un dispositivo activo con FCM token para este usuario.',
    };
  }

  // 2) Enviar notificación push mediante Firebase Admin SDK
  const resultado = await notificationService.sendPushNotification(
    dispositivo.fcm_token,
    'Prueba de notificación',
    'Tu sistema de notificaciones funciona correctamente.',
    { tipo: 'test' }
  );

  if (!resultado.success) {
    return {
      exito: false,
      error: resultado.error || 'FCM_ERROR',
      motivo: 'No se pudo enviar la notificación de prueba.',
    };
  }

  return {
    exito: true,
    error: null,
    motivo: 'Notificación enviada correctamente.',
  };
}
