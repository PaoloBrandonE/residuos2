import * as geofenceService from '../services/geofence.service.js';
import { success } from '../utils/response.js';

function validationError(message) {
  const err = new Error(message);
  err.code = 'BAD_REQUEST';
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}

export async function evaluarGeocercas(req, res, next) {
  try {
    const { idRuta, latitud, longitud } = req.body ?? {};
    const lat = Number(latitud);
    const lng = Number(longitud);

    if (!idRuta || Number.isNaN(lat) || Number.isNaN(lng)) {
      throw validationError('idRuta, latitud y longitud son obligatorios.');
    }
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      throw validationError('Las coordenadas geográficas no son válidas.');
    }

    const usuarios = await geofenceService.obtenerUsuariosANotificar({
      idRuta,
      latitud: lat,
      longitud: lng,
    });

    return success(res, { usuarios, total: usuarios.length });
  } catch (err) {
    next(err);
  }
}
