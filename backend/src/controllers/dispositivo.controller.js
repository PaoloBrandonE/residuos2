import * as dispositivoService from '../services/dispositivo.service.js';
import { success, successMessage } from '../utils/response.js';

const PLATAFORMAS_VALIDAS = ['android', 'ios', 'web'];

function validationError(message) {
  const err = new Error(message);
  err.code = 'BAD_REQUEST';
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}

function formatDispositivo(row) {
  return {
    id: row.id,
    fcmToken: row.fcm_token,
    plataforma: row.plataforma,
    nombreDispositivo: row.nombre_dispositivo ?? null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function formatTokenDispositivo(row) {
  return {
    idDispositivo: row.id_dispositivo,
    fcmToken: row.fcm_token,
    plataforma: row.plataforma,
    modelo: row.modelo ?? null,
    versionApp: row.version_app ?? null,
    activo: row.activo,
    ultimaConexion: row.ultima_conexion ?? null,
    createdAt: row.created_at,
  };
}

/**
 * POST /api/dispositivos/token
 * Registra o actualiza el FCM token del usuario autenticado (JWT).
 * user_id se obtiene automáticamente de req.user.id.
 * Body esperado:
 *   { fcm_token, plataforma, modelo, version_app }
 */
export async function registrarTokenDispositivo(req, res, next) {
  try {
    const { fcm_token, plataforma, modelo, version_app } = req.body ?? {};

    const token = typeof fcm_token === 'string' ? fcm_token.trim() : '';
    const plataformaNormalizada = typeof plataforma === 'string' ? plataforma.trim().toLowerCase() : '';
    const modeloTexto = typeof modelo === 'string' ? modelo.trim() : '';
    const versionAppTexto = typeof version_app === 'string' ? version_app.trim() : '';

    console.log(`[controller] 📥 POST /api/dispositivos/token | user=${req.user.id} platform=${plataformaNormalizada} token=[reservado]...`);

    if (!token || token.length > 4096) {
      throw validationError('fcm_token es obligatorio y debe tener como máximo 4096 caracteres.');
    }
    if (!PLATAFORMAS_VALIDAS.includes(plataformaNormalizada)) {
      throw validationError(`plataforma debe ser una de: ${PLATAFORMAS_VALIDAS.join(', ')}.`);
    }
    if (modeloTexto.length > 255) {
      throw validationError('modelo debe tener como máximo 255 caracteres.');
    }
    if (versionAppTexto.length > 50) {
      throw validationError('version_app debe tener como máximo 50 caracteres.');
    }

    const row = await dispositivoService.registrarTokenDispositivo({
      userId: req.user.id,
      fcmToken: token,
      plataforma: plataformaNormalizada,
      modelo: modeloTexto || null,
      versionApp: versionAppTexto || null,
    });

    console.log(`[controller] ✅ Token registrado: id_dispositivo=${row.id_dispositivo} activo=${row.activo}`);

    return success(res, formatTokenDispositivo(row));
  } catch (err) {
    next(err);
  }
}

export async function registrarDispositivo(req, res, next) {
  try {
    const { fcmToken, plataforma, nombreDispositivo } = req.body ?? {};
    const token = typeof fcmToken === 'string' ? fcmToken.trim() : '';
    const plataformaNormalizada = typeof plataforma === 'string' ? plataforma.trim().toLowerCase() : '';

    if (!token || token.length > 4096) {
      throw validationError('fcmToken es obligatorio y debe tener como máximo 4096 caracteres.');
    }
    if (!PLATAFORMAS_VALIDAS.includes(plataformaNormalizada)) {
      throw validationError(`plataforma debe ser una de: ${PLATAFORMAS_VALIDAS.join(', ')}.`);
    }
    if (nombreDispositivo != null && (typeof nombreDispositivo !== 'string' || nombreDispositivo.trim().length > 255)) {
      throw validationError('nombreDispositivo debe ser texto de hasta 255 caracteres.');
    }

    const row = await dispositivoService.upsertDispositivo({
      userId: req.user.id,
      fcmToken: token,
      plataforma: plataformaNormalizada,
      nombreDispositivo: nombreDispositivo?.trim() || null,
    });

    return success(res, formatDispositivo(row));
  } catch (err) {
    next(err);
  }
}

export async function listDispositivos(req, res, next) {
  try {
    const rows = await dispositivoService.listDispositivosByUser(req.user.id);
    return success(res, { dispositivos: rows.map(formatDispositivo) });
  } catch (err) {
    next(err);
  }
}

export async function eliminarDispositivo(req, res, next) {
  try {
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(req.params.id)) {
      throw validationError('El identificador del dispositivo no es válido.');
    }

    await dispositivoService.deleteDispositivo(req.params.id, req.user.id);
    return successMessage(res, 'Dispositivo eliminado correctamente.');
  } catch (err) {
    next(err);
  }
}
