import { getSupabase } from '../config/supabase.js';
import { validateReporteInput, validateEstadoTransition, ESTADOS_REPORTE } from '../utils/reporte.validation.js';

/**
 * Mapeo de nombres de estado → id_estado en la tabla estados_reporte.
 */
const ESTADO_MAP = {
  'Pendiente': 1,
  'En Proceso': 2,
  'Resuelto': 3,
  'Rechazado': 4,
};

const ESTADO_ID_MAP = Object.fromEntries(
  Object.entries(ESTADO_MAP).map(([k, v]) => [v, k])
);

/**
 * Obtiene el id_estado a partir del nombre del estado.
 */
function getEstadoId(nombre) {
  const id = ESTADO_MAP[nombre];
  if (!id) {
    const err = new Error(`Estado inválido. Usa: ${ESTADOS_REPORTE.join(', ')}`);
    err.statusCode = 400;
    err.code = 'INVALID_ESTADO';
    throw err;
  }
  return id;
}

/**
 * Crea un nuevo reporte ciudadano.
 * @param {Object} params
 * @param {string} params.titulo
 * @param {string} params.descripcion
 * @param {number} params.latitud
 * @param {number} params.longitud
 * @param {string|null} params.fotoUrl
 * @param {string|null} params.userId - UUID del usuario autenticado (opcional)
 * @param {number|null} params.tipoReporteId - id_tipo desde tipos_reporte (opcional, default 1)
 * @param {number|null} params.idZona - id_zona desde zonas (opcional)
 */
export async function createReporte({ titulo, descripcion, latitud, longitud, fotoUrl, userId, tipoReporteId, idZona }) {
  const validated = validateReporteInput({
    descripcion,
    latitud,
    longitud,
    hasFoto: Boolean(fotoUrl),
    titulo,
  });

  const estadoId = getEstadoId('Pendiente');

  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('reportes')
    .insert({
      titulo: validated.titulo,
      descripcion: validated.descripcion,
      latitud: validated.latitud,
      longitud: validated.longitud,
      foto_url: fotoUrl,
      user_id: userId ?? null,
      tipo_reporte_id: tipoReporteId ?? 1,
      estado_id: estadoId,
      id_zona: idZona ?? null,
    })
    .select(`
      *,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .single();

  if (error) throw error;
  return data;
}

/**
 * Lista reportes según filtros. (ADMIN - todos los reportes)
 * @param {Object} filters
 * @param {string} [filters.estado] - Nombre del estado
 * @param {number} [filters.estadoId] - ID del estado
 * @param {number} [filters.idZona] - ID de zona
 * @param {number} [filters.tipoReporteId] - ID de tipo de reporte
 */
export async function listReportes({ estado, estadoId, idZona, tipoReporteId } = {}) {
  const supabase = getSupabase();
  let query = supabase
    .from('reportes')
    .select(`
      *,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .order('created_at', { ascending: false });

  if (estado) {
    const eid = ESTADO_MAP[estado];
    if (eid) query = query.eq('estado_id', eid);
  }
  if (estadoId) query = query.eq('estado_id', estadoId);
  if (idZona) query = query.eq('id_zona', idZona);
  if (tipoReporteId) query = query.eq('tipo_reporte_id', tipoReporteId);

  const { data, error } = await query;
  if (error) throw error;
  return data;
}

/**
 * Reportes recientes para el feed de actividad del ciudadano.
 * La consulta se ordena en la base de datos para que el cliente no dependa
 * del orden de llegada de la respuesta HTTP.
 */
export async function listRecentReportes(limit = 5) {
  const safeLimit = Math.min(Math.max(Number(limit) || 5, 1), 20);
  const { data, error } = await getSupabase()
    .from('reportes')
    .select(`
      id_reporte,
      titulo,
      descripcion,
      foto_url,
      created_at,
      tipo_reporte_id,
      estado_id,
      id_zona,
      user_id,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .order('created_at', { ascending: false })
    .limit(safeLimit);

  if (error) throw error;
  return data ?? [];
}

/**
 * Obtiene un reporte por su ID.
 * @param {number} id - id_reporte
 */
export async function getReporteById(id) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('reportes')
    .select(`
      *,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .eq('id_reporte', id)
    .maybeSingle();

  if (error) throw error;
  return data;
}

/**
 * Lista los reportes del usuario autenticado. (CIUDADANO - mis reportes)
 * @param {string} userId - UUID del usuario
 * @param {Object} filters
 */
export async function listMisReportes(userId, { estado } = {}) {
  const supabase = getSupabase();
  let query = supabase
    .from('reportes')
    .select(`
      *,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .eq('user_id', userId)
    .order('created_at', { ascending: false });

  if (estado) {
    const eid = ESTADO_MAP[estado];
    if (eid) query = query.eq('estado_id', eid);
  }

  const { data, error } = await query;
  if (error) throw error;
  return data;
}

/**
 * Obtiene un reporte del usuario autenticado. Valida pertenencia.
 * @param {number} id - id_reporte
 * @param {string} userId - UUID del usuario
 * @returns {Promise<Object>} reporte
 * @throws {Error} con statusCode 403 si no pertenece al usuario
 */
export async function getMisReporteById(id, userId) {
  const reporte = await getReporteById(id);
  if (!reporte) {
    const err = new Error('El reporte no fue encontrado.');
    err.statusCode = 404;
    err.code = 'NOT_FOUND';
    throw err;
  }

  // Verificar pertenencia
  if (reporte.user_id !== userId) {
    const err = new Error('No tienes permiso para ver este reporte.');
    err.statusCode = 403;
    err.code = 'FORBIDDEN';
    throw err;
  }

  return reporte;
}

/**
 * Actualiza el estado de un reporte (solo admin).
 * @param {number} id - id_reporte
 * @param {string} nuevoEstado - Nombre del nuevo estado
 * @param {string|null} adminId - UUID del admin que realiza el cambio
 */
export async function updateEstadoReporte(id, nuevoEstado, adminId) {
  // Obtener reporte actual
  const actual = await getReporteById(id);
  if (!actual) {
    const err = new Error('El reporte no fue encontrado.');
    err.statusCode = 404;
    err.code = 'NOT_FOUND';
    throw err;
  }

  // Obtener nombre del estado actual desde la relación
  const estadoActualNombre = actual.estado?.nombre || null;

  // Validar transición
  validateEstadoTransition(estadoActualNombre, nuevoEstado);

  const nuevoEstadoId = getEstadoId(nuevoEstado);

  // Construir payload
  const payload = { estado_id: nuevoEstadoId };

  // Si el nuevo estado es Resuelto, registramos quién lo resolvió
  if (nuevoEstado === 'Resuelto') {
    payload.resuelto_por = adminId ?? null;
  } else {
    payload.resuelto_por = null;
  }

  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('reportes')
    .update(payload)
    .eq('id_reporte', id)
    .select(`
      *,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .maybeSingle();

  if (error) throw error;
  if (!data) {
    const err = new Error('El reporte no fue encontrado.');
    err.statusCode = 404;
    err.code = 'NOT_FOUND';
    throw err;
  }
  return data;
}

/**
 * Lista solo reportes resueltos para el público.
 * Oculta datos personales del ciudadano.
 */
export async function listReportesResueltos() {
  const estadoResueltoId = getEstadoId('Resuelto');

  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('reportes')
    .select(`
      id_reporte,
      titulo,
      descripcion,
      latitud,
      longitud,
      foto_url,
      created_at,
      updated_at,
      resuelto_por,
      estado:estado_id (id_estado, nombre),
      tipo:tipo_reporte_id (id_tipo, nombre),
      zona:id_zona (id_zona, nombre)
    `)
    .eq('estado_id', estadoResueltoId)
    .order('updated_at', { ascending: false });

  if (error) throw error;

  // Ocultar datos sensibles: no exponemos user_id, solo datos públicos
  return (data || []).map((row) => ({
    id_reporte: row.id_reporte,
    titulo: row.titulo,
    descripcion: row.descripcion,
    latitud: row.latitud,
    longitud: row.longitud,
    foto_url: row.foto_url,
    created_at: row.created_at,
    updated_at: row.updated_at,
    estado: row.estado,
    tipo: row.tipo,
    zona: row.zona,
  }));
}
