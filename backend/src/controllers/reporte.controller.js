import * as reporteService from '../services/reporte.service.js';
import * as reporteStorageService from '../services/reporte-storage.service.js';
import { success } from '../utils/response.js';
import { DISTRITOS_CUSCO } from '../utils/reporte.validation.js';

/**
 * Formatea un reporte para la respuesta API (camelCase).
 * Incluye relaciones anidadas de estado, tipo, zona y nombre del ciudadano.
 */
function formatReporte(row) {
  if (!row) return null;

  return {
    idReporte: row.id_reporte,
    titulo: row.titulo,
    descripcion: row.descripcion,
    latitud: Number(row.latitud),
    longitud: Number(row.longitud),
    fotoUrl: row.foto_url ?? null,
    estado: row.estado?.nombre || null,
    estadoId: row.estado?.id_estado || null,
    tipo: row.tipo?.nombre || null,
    tipoId: row.tipo?.id_tipo || null,
    zona: row.zona?.nombre || null,
    zonaId: row.zona?.id_zona || null,
    userId: row.user_id ?? null,
    resueltoPor: row.resuelto_por ?? null,
    createdAt: row.created_at,
    updatedAt: row.updated_at ?? null,
  };
}

/**
 * GET /api/reportes/distritos
 * Público - lista distritos válidos de Cusco
 */
export function getDistritos(_req, res) {
  return success(res, { distritos: DISTRITOS_CUSCO });
}

/**
 * POST /api/reportes
 * Ciudadano - crear un nuevo reporte (autenticación opcional)
 */
export async function createReporte(req, res, next) {
  let uploadedPhotoPath = null;

  try {
    const { titulo, descripcion, latitud, longitud, tipoReporteId, idZona } = req.body;
    const uploadedPhoto = req.file
      ? await reporteStorageService.uploadReporteFoto(req.file)
      : null;
    uploadedPhotoPath = uploadedPhoto?.path ?? null;

    const row = await reporteService.createReporte({
      titulo,
      descripcion,
      latitud,
      longitud,
      fotoUrl: uploadedPhoto?.publicUrl ?? null,
      userId: req.user?.id,
      tipoReporteId: tipoReporteId ? Number(tipoReporteId) : null,
      idZona: idZona ? Number(idZona) : null,
    });

    return success(res, formatReporte(row), 201);
  } catch (err) {
    if (uploadedPhotoPath) {
      await reporteStorageService.removeReporteFoto(uploadedPhotoPath);
    }
    next(err);
  }
}

/**
 * GET /api/reportes
 * Admin - listar todos los reportes con filtros
 */
export async function listReportes(req, res, next) {
  try {
    const { estado, estadoId, idZona, tipoReporteId } = req.query;
    const rows = await reporteService.listReportes({
      estado,
      estadoId,
      idZona: idZona ? Number(idZona) : undefined,
      tipoReporteId: tipoReporteId ? Number(tipoReporteId) : undefined,
    });

    const reportes = rows.map(formatReporte);
    return success(res, { reportes });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/reportes/:id
 * Admin - obtener un reporte por ID
 */
export async function getReporte(req, res, next) {
  try {
    const { id } = req.params;
    const row = await reporteService.getReporteById(Number(id));
    return success(res, formatReporte(row));
  } catch (err) {
    next(err);
  }
}

/**
 * PATCH /api/reportes/:id/estado
 * Admin - actualizar estado de un reporte
 */
export async function updateEstadoReporte(req, res, next) {
  try {
    const { id } = req.params;
    const { estado } = req.body;
    const updated = await reporteService.updateEstadoReporte(Number(id), estado, req.user.id);
    return success(res, formatReporte(updated));
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/reportes/zona/:idZona
 * Ciudadano - listar reportes de una zona
 */
export async function listReportesPorZona(req, res, next) {
  try {
    const { idZona } = req.params;
    const rows = await reporteService.listReportes({ idZona: Number(idZona) });
    const reportes = rows.map(formatReporte);
    return success(res, { reportes });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/reportes/recientes
 * Feed autenticado con los últimos reportes reales registrados.
 */
export async function listReportesRecientes(req, res, next) {
  try {
    const limit = Number(req.query.limit) || 5;
    const rows = await reporteService.listRecentReportes(limit);
    return success(res, { reportes: rows.map(formatReporte) });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/reportes/resueltos
 * Público - listar reportes resueltos (sin datos personales)
 */
export async function listReportesResueltosPublic(_req, res, next) {
  try {
    const rows = await reporteService.listResueltos();
    const reportes = rows.map((r) => ({
      idReporte: r.id_reporte,
      titulo: r.titulo,
      descripcion: r.descripcion,
      latitud: Number(r.latitud),
      longitud: Number(r.longitud),
      fotoUrl: r.foto_url ?? null,
      zona: r.zona?.nombre || null,
      tipo: r.tipo?.nombre || null,
      createdAt: r.created_at,
    }));
    return success(res, { reportes });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/mis-reportes
 * Ciudadano - listar los reportes del usuario autenticado
 */
export async function listMisReportes(req, res, next) {
  try {
    const { estado } = req.query;
    const rows = await reporteService.listMisReportes(req.user.id, { estado });
    const reportes = rows.map(formatReporte);
    return success(res, { reportes });
  } catch (err) {
    next(err);
  }
}

/**
 * GET /api/mis-reportes/:id
 * Ciudadano - obtener un reporte propio con validación de pertenencia
 */
export async function getMisReporte(req, res, next) {
  try {
    const { id } = req.params;
    const row = await reporteService.getMisReporteById(Number(id), req.user.id);
    return success(res, formatReporte(row));
  } catch (err) {
    next(err);
  }
}
