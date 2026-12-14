import * as botService from '../services/bot.service.js';
import { success } from '../utils/response.js';

function validationError(message) {
  const err = new Error(message);
  err.code = 'BAD_REQUEST';
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}

export async function getHorarios(req, res, next) {
  try {
    const { zona, lugar } = req.query;

    if (typeof zona !== 'string' || !zona.trim()) {
      throw validationError('El parámetro "zona" es obligatorio.');
    }
    if (typeof lugar !== 'string' || !lugar.trim()) {
      throw validationError('El parámetro "lugar" es obligatorio.');
    }

    const resultado = await botService.buscarHorarios({ zona, lugar });
    return success(res, resultado);
  } catch (err) {
    next(err);
  }
}
