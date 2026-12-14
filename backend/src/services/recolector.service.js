import { getSupabase } from '../config/supabase.js';
import { evaluarGeocercasRecolector } from './geofence.service.js';

function validationError(message, code) {
  const err = new Error(message);
  err.code = code;
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}

export async function guardarUbicacion(userId, { latitud, longitud } = {}) {
  // ── ETAPA 1: Ubicación recibida ────────────────────────────────
  console.log('[ubicacion] ════════════════════════════════════════════════');
  console.log('[ubicacion] 📥 ETAPA 1/7 — Ubicación recibida');

  const lat = Number(latitud);
  const lng = Number(longitud);

  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    const errMsg = 'latitud y longitud son obligatorias y deben ser numéricas.';
    console.error(`[ubicacion] ❌ Validación fallida: ${errMsg}`);
    throw validationError(errMsg, 'LOCATION_REQUIRED');
  }
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    const errMsg = 'Las coordenadas geográficas no son válidas.';
    console.error(`[ubicacion] ❌ Validación fallida: ${errMsg}`);
    throw validationError(errMsg, 'INVALID_COORDINATES');
  }

  console.log(`[ubicacion] ✅ Coordenadas válidas: lat=${lat}, lng=${lng}`);
  console.log(`[ubicacion] 👤 Recolector autenticado: user_id=${userId}`);

  // ── ETAPA 2: Ubicación guardada ─────────────────────────────────
  console.log('[ubicacion] 💾 ETAPA 2/7 — Guardando en ubicaciones_recolector...');

  const { data, error } = await getSupabase()
    .from('ubicaciones_recolector')
    .upsert(
      {
        user_id: userId,
        latitud: lat,
        longitud: lng,
        updated_at: new Date().toISOString(),
      },
      { onConflict: 'user_id' }
    )
    .select('user_id, latitud, longitud, updated_at')
    .single();

  if (error) {
    console.error('[ubicacion] ❌ Error al hacer upsert en Supabase:', error.message);
    throw error;
  }

  console.log(
    `[ubicacion] ✅ Ubicación guardada: user_id=${data?.user_id}, lat=${data?.latitud}, ` +
    `lng=${data?.longitud}, updated_at=${data?.updated_at ?? new Date().toISOString()}`
  );

  // ── ETAPAS 3-7: Continúa en geofence.service.js ─────────────────
  console.log('[ubicacion] 🛰️  Delegando etapas 3-7 a geofence.service.js...');

  // Manejo independiente: si falla la evaluación de geocercas,
  // la ubicación ya fue guardada y el endpoint responde 200.
  try {
    const resultadoGeocerca = await evaluarGeocercasRecolector({ userId, latitud: lat, longitud: lng });
    console.log(`[ubicacion] ✅ evaluarGeocercasRecolector completado. Notificados: ${resultadoGeocerca?.notificados?.length ?? 0}`);
  } catch (err) {
    console.error('[ubicacion] ❌❌❌ ERROR COMPLETO al evaluar geocercas ❌❌❌');
    console.error(`[ubicacion]   Mensaje: ${err.message}`);
    console.error(`[ubicacion]   Stack: ${err.stack}`);
  }

  return data;
}

/** Lista recolectores y la última ubicación que cada uno reportó.
 * No crea ni modifica registros: compone datos de users, perfil_usuario
 * y ubicaciones_recolector, que ya existen en el esquema vigente.
 */
export async function listarRecolectoresConUbicacion() {
  const supabase = getSupabase();
  const { data: recolectores, error: recolectoresError } = await supabase
    .from('users')
    .select('id, email, activo, perfil_usuario(nombre, primer_apellido, segundo_apellido, avatar_url), roles!inner(nombre)')
    .eq('roles.nombre', 'Recolector')
    .order('email');
  if (recolectoresError) throw recolectoresError;

  const { data: ubicaciones, error: ubicacionesError } = await supabase
    .from('ubicaciones_recolector')
    .select('user_id, latitud, longitud, updated_at');
  if (ubicacionesError) throw ubicacionesError;

  const ubicacionPorUsuario = new Map((ubicaciones ?? []).map((u) => [u.user_id, u]));
  return (recolectores ?? []).map((recolector) => {
    const perfil = Array.isArray(recolector.perfil_usuario)
      ? recolector.perfil_usuario[0]
      : recolector.perfil_usuario;
    const ubicacion = ubicacionPorUsuario.get(recolector.id);
    const nombres = [perfil?.nombre, perfil?.primer_apellido, perfil?.segundo_apellido]
      .filter(Boolean)
      .join(' ');
    return {
      id: recolector.id,
      nombre: nombres || recolector.email,
      email: recolector.email,
      activo: recolector.activo,
      avatarUrl: perfil?.avatar_url ?? null,
      ubicacion: ubicacion
        ? {
            latitud: Number(ubicacion.latitud),
            longitud: Number(ubicacion.longitud),
            actualizadaEn: ubicacion.updated_at,
          }
        : null,
    };
  });
}
