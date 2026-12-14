export const DISTRITOS_CUSCO = [
  'Cusco',
  'Wanchaq',
  'Santiago',
  'San Sebastián',
  'San Jerónimo',
  'Saylla',
  'Poroy',
  'Ccorca',
  'San Salvador',
  'Otro',
];

export const ESTADOS_REPORTE = ['Pendiente', 'En Proceso', 'Resuelto', 'Rechazado'];

export function validateReporteInput({ descripcion, latitud, longitud, hasFoto, titulo }) {
  if (!descripcion || !String(descripcion).trim()) {
    throw validationError('La descripción del incidente es obligatoria.', 'DESCRIPTION_REQUIRED');
  }

  const desc = String(descripcion).trim();
  if (desc.length < 10) {
    throw validationError(
      'La descripción debe tener al menos 10 caracteres.',
      'DESCRIPTION_TOO_SHORT'
    );
  }

  const tit = titulo ? String(titulo).trim().slice(0, 255) : null;

  const lat = parseFloat(latitud);
  const lng = parseFloat(longitud);

  if (Number.isNaN(lat) || Number.isNaN(lng)) {
    throw validationError(
      'La ubicación geográfica (latitud y longitud) es obligatoria.',
      'LOCATION_REQUIRED'
    );
  }

  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    throw validationError('Las coordenadas geográficas no son válidas.', 'INVALID_COORDINATES');
  }

  if (!hasFoto) {
    throw validationError(
      'Debes adjuntar una fotografía como evidencia del incidente.',
      'PHOTO_REQUIRED'
    );
  }

  return {
    descripcion: desc,
    titulo: tit,
    latitud: lat,
    longitud: lng,
  };
}

/**
 * Valida que la transición de estado sea válida.
 * Lanza error si es inválida.
 */
export function validateEstadoTransition(estadoActual, nuevoEstado) {
  if (!ESTADOS_REPORTE.includes(nuevoEstado)) {
    const err = new Error(`Estado inválido. Usa: ${ESTADOS_REPORTE.join(', ')}`);
    err.statusCode = 400;
    err.code = 'INVALID_ESTADO';
    throw err;
  }

  const ESTADOS_FINALES = ['Resuelto', 'Rechazado'];
  if (ESTADOS_FINALES.includes(estadoActual) && nuevoEstado === 'Pendiente') {
    const err = new Error(
      `El reporte ya está en estado "${estadoActual}" y no puede volver a "Pendiente". Usa "En Proceso" para reabrirlo.`
    );
    err.statusCode = 409;
    err.code = 'INVALID_TRANSITION';
    throw err;
  }
}

function validationError(message, code) {
  const err = new Error(message);
  err.code = code;
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}