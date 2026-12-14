import * as notificacionService from '../services/notificacion.service.js';
import { success } from '../utils/response.js';

export async function listNotificaciones(req, res, next) {
  try {
    const limit = Math.min(parseInt(req.query.limit) || 50, 100);
    const offset = parseInt(req.query.offset) || 0;

    const result = await notificacionService.listNotificaciones(req.user.id, { limit, offset });
    return success(res, result);
  } catch (err) {
    next(err);
  }
}

export async function marcarLeida(req, res, next) {
  try {
    const notificacionId = parseInt(req.params.id);
    if (isNaN(notificacionId)) {
      const err = new Error('ID de notificación inválido.');
      err.code = 'INVALID_ID';
      err.statusCode = 400;
      err.isValidation = true;
      throw err;
    }

    const notificacion = await notificacionService.marcarLeida(req.user.id, notificacionId);
    return success(res, { notificacion });
  } catch (err) {
    next(err);
  }
}

export async function marcarTodasLeidas(req, res, next) {
  try {
    const result = await notificacionService.marcarTodasLeidas(req.user.id);
    return success(res, result);
  } catch (err) {
    next(err);
  }
}

/**
 * POST /api/notificaciones/test
 * Envía una notificación push de prueba al usuario autenticado.
 * Busca el FCM token activo en `dispositivos` y envía mediante FCM.
 * Responde: { exito, error, motivo }
 */
export async function enviarNotificacionPrueba(req, res, next) {
  try {
    const resultado = await notificacionService.enviarNotificacionPrueba(
      req.user.id
    );
    return success(res, resultado);
  } catch (err) {
    next(err);
  }
}
