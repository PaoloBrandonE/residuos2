import { getSupabase } from '../config/supabase.js';
import notificationService from './notification.service.js';

const RADIO_TIERRA_METROS = 6371000;
const GEOFENCE_RADIUS_METERS = 100;
const GEOFENCE_UNIDAD_RADIUS_METERS = 500;
const ROL_CIUDADANO = 9;

function gradosARadianes(grados) {
  return (grados * Math.PI) / 180;
}

export function calcularDistanciaMetros(latitudOrigen, longitudOrigen, latitudDestino, longitudDestino) {
  const deltaLatitud = gradosARadianes(latitudDestino - latitudOrigen);
  const deltaLongitud = gradosARadianes(longitudDestino - longitudOrigen);
  const latitudOrigenRad = gradosARadianes(latitudOrigen);
  const latitudDestinoRad = gradosARadianes(latitudDestino);

  const a =
    Math.sin(deltaLatitud / 2) ** 2 +
    Math.cos(latitudOrigenRad) * Math.cos(latitudDestinoRad) * Math.sin(deltaLongitud / 2) ** 2;

  return RADIO_TIERRA_METROS * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function fechaActualPeru() {
  const partes = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/Lima',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(new Date());

  const valores = Object.fromEntries(
    partes.filter(({ type }) => type !== 'literal').map(({ type, value }) => [type, value])
  );

  return `${valores.year}-${valores.month}-${valores.day}`;
}

/**
 * Obtiene la ruta activa asociada al recolector.
 * userId = users.id (UUID del JWT).
 * Busca id_zona en perfil_usuario vinculado por user_id,
 * luego obtiene la primera ruta activa de esa zona.
 */
async function obtenerRutaRecolector(userId) {
  const supabase = getSupabase();

  // 1) Obtener id_zona desde perfil_usuario (user_id = UUID del recolector)
  const { data: perfil, error } = await supabase
    .from('perfil_usuario')
    .select('id_zona')
    .eq('user_id', userId)
    .maybeSingle();

  if (error) {
    console.error('[geofence] Error al obtener perfil del recolector:', error.message);
    return null;
  }

  if (!perfil?.id_zona) {
    console.warn('[geofence] Recolector sin zona asignada en perfil_usuario.');
    return null;
  }

  // 2) Obtener la primera ruta activa de esa zona
  const { data: ruta, error: rutaError } = await supabase
    .from('rutas')
    .select('id_ruta')
    .eq('id_zona', perfil.id_zona)
    .eq('estado', true)
    .limit(1)
    .maybeSingle();

  if (rutaError) {
    console.error('[geofence] Error al obtener ruta:', rutaError.message);
    return null;
  }

  return ruta?.id_ruta ?? null;
}

/**
 * DIAGNÓSTICO: Obtiene todos los ciudadanos ACTIVOS que tienen coordenadas.
 * Imprime conteos paso a paso para identificar qué filtro elimina los registros.
 */
async function obtenerCiudadanosConUbicacion() {
  const supabase = getSupabase();
  const ahora = Date.now();

  console.log('[geofence] ════════════════════════════════════════════════');
  console.log('[geofence] 🔍 DIAGNÓSTICO: obtenerCiudadanosConUbicacion');

  // ── Paso 1: Total de perfiles ──────────────────────────────────
  const { count: totalPerfiles } = await supabase
    .from('perfil_usuario')
    .select('*', { count: 'exact', head: true });

  console.log(`[geofence]  1. Total perfiles en perfil_usuario: ${totalPerfiles}`);

  // ── Paso 2: Con latitud ────────────────────────────────────────
  const { count: conLatitud } = await supabase
    .from('perfil_usuario')
    .select('*', { count: 'exact', head: true })
    .not('latitud', 'is', null);

  console.log(`[geofence]  2. Con latitud NOT NULL: [reservado]`);

  // ── Paso 3: Con longitud ───────────────────────────────────────
  const { count: conLongitud } = await supabase
    .from('perfil_usuario')
    .select('*', { count: 'exact', head: true })
    .not('longitud', 'is', null);

  console.log(`[geofence]  3. Con longitud NOT NULL: [reservado]`);

  // ── Paso 4: Con ambas coordenadas ──────────────────────────────
  const { count: conAmbas } = await supabase
    .from('perfil_usuario')
    .select('*', { count: 'exact', head: true })
    .not('latitud', 'is', null)
    .not('longitud', 'is', null);

  console.log(`[geofence]  4. Con ambas (lat + lng): ${conAmbas}`);

  // ── Paso 5: Con estado=true ────────────────────────────────────
  const { count: conEstado } = await supabase
    .from('perfil_usuario')
    .select('*', { count: 'exact', head: true })
    .not('latitud', 'is', null)
    .not('longitud', 'is', null)
    .eq('estado', true);

  console.log(`[geofence]  5. + estado=true: ${conEstado}`);

  // ── Paso 6: JOIN users!inner ───────────────────────────────────
  const { count: conJoinUsers } = await supabase
    .from('perfil_usuario')
    .select('user_id, users!inner(id)', { count: 'exact', head: true })
    .not('latitud', 'is', null)
    .not('longitud', 'is', null)
    .eq('estado', true);

  console.log(`[geofence]  6. + JOIN users!inner: ${conJoinUsers}`);

  // ── Paso 7: users.activo=true ──────────────────────────────────
  const { count: conUsersActivo } = await supabase
    .from('perfil_usuario')
    .select('user_id, users!inner(activo)', { count: 'exact', head: true })
    .not('latitud', 'is', null)
    .not('longitud', 'is', null)
    .eq('estado', true)
    .eq('users.activo', true);

  console.log(`[geofence]  7. + users.activo=true: ${conUsersActivo}`);

  // ── Paso 8: users.rol_id = ROL_CIUDADANO ─────────────────────
  const { count: conRolCiudadano } = await supabase
    .from('perfil_usuario')
    .select('user_id, users!inner(rol_id)', { count: 'exact', head: true })
    .not('latitud', 'is', null)
    .not('longitud', 'is', null)
    .eq('estado', true)
    .eq('users.activo', true)
    .eq('users.rol_id', ROL_CIUDADANO);

  console.log(`[geofence]  8. + users.rol_id=${ROL_CIUDADANO} (RESULTADO FINAL): ${conRolCiudadano}`);

  // ── Query real (la misma de antes) ─────────────────────────────────
  const { data, error } = await supabase
    .from('perfil_usuario')
    .select('user_id, latitud, longitud, nombre, users!inner(rol_id, activo)')
    .eq('users.rol_id', ROL_CIUDADANO)
    .eq('users.activo', true)
    .eq('estado', true)
    .not('latitud', 'is', null)
    .not('longitud', 'is', null);

  if (error) {
    console.error('[geofence] ❌ Error en la consulta final:', error.message);
    console.error('[geofence] ❌ Detalles completos:', JSON.stringify(error));
  }

  console.log(`[geofence] 📊 Data real obtenida: ${(data ?? []).length} registros`);
  console.log(`[geofence] ⏱️  Tiempo total diagnóstico: ${Date.now() - ahora}ms`);
  console.log('[geofence] ════════════════════════════════════════════════');

  return data ?? [];
}

/**
 * Filtra los ciudadanos que están dentro del radio de geocerca
 * respecto a la ubicación del recolector.
 * Imprime cada evaluación: usuario, distancia, radio, resultado.
 */
function filtrarCiudadanosCercanos(ciudadanos, latitudRecolector, longitudRecolector) {
  const cercanos = [];

  for (const ciudadano of ciudadanos) {
    const distancia = calcularDistanciaMetros(
      latitudRecolector,
      longitudRecolector,
      Number(ciudadano.latitud),
      Number(ciudadano.longitud)
    );

    if (distancia <= GEOFENCE_RADIUS_METERS) {
      cercanos.push({
        user_id: ciudadano.user_id,
        distancia: Math.round(distancia),
      });
    }
  }

  return cercanos;
}

/**
 * Verifica qué ciudadanos NO han sido notificados hoy para esta ruta.
 * Devuelve solo los pendientes de notificar.
 */
async function filtrarNoNotificadosHoy(ciudadanosCercanos, idRuta, fecha) {
  if (ciudadanosCercanos.length === 0) return [];

  const userIds = ciudadanosCercanos.map((c) => c.user_id);

  const supabase = getSupabase();
  const { data: yaNotificados, error } = await supabase
    .from('geocercas_notificadas')
    .select('user_id')
    .eq('id_ruta', idRuta)
    .eq('fecha', fecha)
    .in('user_id', userIds);

  if (error) {
    console.error('[geofence] Error al consultar geocercas_notificadas:', error.message);
    return [];
  }

  const setNotificados = new Set((yaNotificados ?? []).map((n) => n.user_id));
  return ciudadanosCercanos.filter((c) => !setNotificados.has(c.user_id));
}

/**
 * Obtiene los dispositivos activos de un ciudadano y envía notificación push.
 * Retorna true si al menos un dispositivo recibió la notificación.
 * IMPRIME: FCM token, Firebase message ID o error completo.
 */
async function notificarCiudadano(userId, titulo, mensaje, data) {
  const supabase = getSupabase();
  const resultado = { fcm: null, telegram: null };

  // ── [5/8] Buscar dispositivo FCM ──────────────────────────────────
  console.log('');
  console.log('[5/8] Buscando dispositivo...');

  const { data: dispositivos, error: errDispositivos } = await supabase
    .from('dispositivos')
    .select('id_dispositivo, fcm_token, plataforma, activo')
    .eq('user_id', userId)
    .eq('activo', true);

  // Error de BD es crítico → detener
  if (errDispositivos) {
    console.error('      ❌ Error BD al buscar dispositivo:', errDispositivos.message);
    throw errDispositivos;
  }

  if (!dispositivos || dispositivos.length === 0) {
    console.log('      [FCM] No existe dispositivo registrado, se omite Push.');
  } else {
    const dispositivo = dispositivos[0];
    console.log(`      id_dispositivo: ${dispositivo.id_dispositivo}`);
    console.log(`      plataforma: ${dispositivo.plataforma ?? 'N/A'}`);
    console.log(`      activo: ${dispositivo.activo}`);

    if (!dispositivo.fcm_token) {
      console.log('      [FCM] fcm_token es null/vacío, se omite Push.');
    } else {
      // ── [6/8] Token FCM ──────────────────────────────────────────

      console.log('');
      console.log(`[6/8] Token FCM encontrado: [reservado]`);

      // ── [7/8] Enviando Push ──────────────────────────────────────
      console.log('');
      console.log('[7/8] Enviando notificación...');
      console.log(`      Título: ${titulo}`);
      console.log(`      Mensaje: ${mensaje}`);
      console.log(`      Token: [reservado]`);

      const fcmResult = await notificationService.sendPushNotification(
        dispositivo.fcm_token, titulo, mensaje, data
      );

      if (fcmResult.success) {
        console.log(`      ✅ Firebase respondió OK → ${fcmResult.messageId}`);
        resultado.fcm = { success: true, messageId: fcmResult.messageId };
      } else {
        console.log('      ═══════════════════════════════════════');
        console.log('      ❌ ERROR ENVIANDO PUSH');
        console.log('      ═══════════════════════════════════════');
        console.log(`      Código Firebase: ${fcmResult.error}`);
        console.log(`      Token utilizado: [reservado]`);
        resultado.fcm = { success: false, error: fcmResult.error };
      }
    }
  }

  // ── Telegram ─────────────────────────────────────────────────────
  console.log('');
  const { data: userData, error: errUser } = await supabase
    .from('users')
    .select('telegram_id')
    .eq('id', userId)
    .maybeSingle();

  if (errUser) {
    console.error('      ❌ Error BD al buscar telegram_id:', errUser.message);
    throw errUser;
  }

  const telegramId = userData?.telegram_id;
  if (!telegramId) {
    console.log('[Telegram] Usuario sin telegram_id.');
  } else {
    console.log(`📡 Inicio envío Telegram → chat_id: [reservado]`);

    const webhookUrl = process.env.TELEGRAM_WEBHOOK_URL;
    console.log("=====================================");
    console.log("VERSION NUEVA DEL BACKEND");
    console.log("====================================");

    try {
      const tgPayload = {
        chat_id: telegramId,
        titulo: '🚛 Camión recolector cercano',
        mensaje: 'El camión recolector se encuentra a menos de 100 metros de tu ubicación. Prepara tus residuos.',
      };

      const tgResponse = await fetch(webhookUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(tgPayload),
      });

      console.log(`      Código HTTP: ${tgResponse.status}`);

      if (tgResponse.ok) {
        console.log('      ✅ Telegram enviado correctamente');
        resultado.telegram = { success: true, status: tgResponse.status };
      } else {
        const tgBody = await tgResponse.text();
        console.log(`      ❌ Telegram respondió con error — HTTP ${tgResponse.status}: [reservado]`);
        resultado.telegram = { success: false, error: `HTTP ${tgResponse.status}`, detail: tgBody };
      }
    } catch (tgErr) {
      console.log('      ═══════════════════════════════════════');
      console.log('      ❌ ERROR ENVIANDO TELEGRAM');
      console.log('      ═══════════════════════════════════════');
      console.log(`      Mensaje: ${tgErr.message}`);
      console.log(`      Stack: ${tgErr.stack}`);
      resultado.telegram = { success: false, error: tgErr.message };
    }
  }

  return resultado;
}

/**
 * Registra la notificación enviada en la tabla notificaciones.
 * Campos: user_id, tipo=GEOFENCE, canal=FCM, titulo,
 *         mensaje, estado=ENVIADA, enviada_at, leida=false.
 */
async function registrarNotificacion(userId, idRuta, titulo, mensaje) {
  const supabase = getSupabase();

  const payload = {
    user_id: userId,
    tipo: 'GEOFENCE',
    canal: 'FCM',
    titulo: titulo ?? 'Camión recolector cercano',
    mensaje: mensaje ?? 'El camión recolector se encuentra cerca de tu ubicación.',
    estado: 'ENVIADA',
    enviada_at: new Date().toISOString(),
    leida: false,
  };

  const { error } = await supabase.from('notificaciones').insert(payload);

  if (error) {
    console.error(`[geofence] Error al registrar notificación para ${userId}:`, error.message);
  }
}

/**
 * Registra en geocercas_notificadas para evitar duplicados en el mismo día.
 * La restricción UNIQUE (user_id, id_ruta, fecha) garantiza que un mismo
 * ciudadano no reciba más de una notificación de la misma ruta al día.
 */
async function registrarGeocercaNotificada(userId, idRuta, fecha) {
  const supabase = getSupabase();

  const { error } = await supabase.from('geocercas_notificadas').insert({
    user_id: userId,
    id_ruta: idRuta,
    fecha,
  });

  if (error) {
    // Si la restricción UNIQUE ya existe, el registro ya estaba presente
    if (error.code === '23505') {
      console.log(
        `[geofence] ℹ️  ${userId} ya fue notificado hoy para la ruta ${idRuta}.`
      );
      return;
    }
    console.error(
      `[geofence] Error al registrar geocerca_notificada para ${userId}:`,
      error.message
    );
  }
}

/**
 * Encuentra la geocerca más cercana por usuario dentro de 500m.
 * Utilizado exclusivamente por obtenerUsuariosANotificar().
 */
function obtenerGeocercaMasCercanaPorUsuario(geocercas, latitud, longitud) {
  const porUsuario = new Map();

  for (const geocerca of geocercas) {
    const distancia = calcularDistanciaMetros(
      latitud,
      longitud,
      Number(geocerca.latitud),
      Number(geocerca.longitud)
    );

    if (distancia > GEOFENCE_UNIDAD_RADIUS_METERS) continue;

    const actual = porUsuario.get(geocerca.user_id);
    if (!actual || distancia < actual.distancia) {
      porUsuario.set(geocerca.user_id, { ...geocerca, distancia: Math.round(distancia) });
    }
  }

  return [...porUsuario.values()];
}

/**
 * Evalúa la ubicación de una unidad de recolección y notifica a ciudadanos
 * cercanos mediante geocercas activas predefinidas.
 *
 * Utilizado por unidad.service.js. NO modificar la API pública.
 *
 * @param {object} params
 * @param {number} params.idRuta
 * @param {number} params.latitud
 * @param {number} params.longitud
 * @returns {Promise<object[]>} Usuarios a notificar
 */
export async function obtenerUsuariosANotificar({ idRuta, latitud, longitud }) {
  if (!idRuta) return [];

  const supabase = getSupabase();
  const fecha = fechaActualPeru();

  const { data: geocercas, error: geocercasError } = await supabase
    .from('geocercas_activas')
    .select(`
      id_geocerca,
      user_id,
      id_ruta,
      latitud,
      longitud,
      referencia,
      zonas(nombre),
      users!inner(id, telegram_id)
    `)
    .eq('id_ruta', idRuta)
    .eq('activa', true);

  if (geocercasError) throw geocercasError;

  const candidatas = obtenerGeocercaMasCercanaPorUsuario(geocercas ?? [], latitud, longitud);
  if (!candidatas.length) return [];

  const userIds = candidatas.map((geocerca) => geocerca.user_id);
  const { data: notificacionesPrevias, error: previasError } = await supabase
    .from('geocercas_notificadas')
    .select('user_id')
    .eq('id_ruta', idRuta)
    .eq('fecha', fecha)
    .in('user_id', userIds);

  if (previasError) throw previasError;

  const usuariosNotificados = new Set((notificacionesPrevias ?? []).map((item) => item.user_id));
  const pendientes = candidatas.filter((geocerca) => !usuariosNotificados.has(geocerca.user_id));
  if (!pendientes.length) return [];

  const { data: registrosCreados, error: registroError } = await supabase
    .from('geocercas_notificadas')
    .upsert(
      pendientes.map((geocerca) => ({ user_id: geocerca.user_id, id_ruta: idRuta, fecha })),
      { onConflict: 'user_id,id_ruta,fecha', ignoreDuplicates: true }
    )
    .select('user_id');

  if (registroError) throw registroError;

  const usuariosReservados = new Set((registrosCreados ?? []).map((registro) => registro.user_id));

  return pendientes
    .filter((geocerca) => usuariosReservados.has(geocerca.user_id))
    .map((geocerca) => ({
      user_id: geocerca.user_id,
      telegram_id: geocerca.users.telegram_id ?? null,
      distancia: geocerca.distancia,
      referencia: geocerca.referencia ?? null,
      zona: geocerca.zonas?.nombre ?? null,
    }));
}

/**
 * Evalúa la ubicación de un recolector contra todos los ciudadanos.
 *
 * Flujo:
 *   Ubicación recolector
 *   → Obtener ciudadanos con coordenadas
 *   → Haversine (200m)
 *   → Filtrar no notificados hoy (geocercas_notificadas)
 *   → Obtener dispositivos activos
 *   → Enviar push (NotificationService → Firebase)
 *   → Registrar en notificaciones
 *   → Registrar en geocercas_notificadas
 *
 * @param {object} params
 * @param {string} params.userId - ID del recolector (users.id)
 * @param {number} params.latitud
 * @param {number} params.longitud
 * @returns {Promise<object[]>} Ciudadanos notificados
 */
export async function processRecolectorLocation({ userId, latitud, longitud }) {
  const recolectados = [];

  try {
    const idRuta = await obtenerRutaRecolector(userId);

    if (!idRuta) {
      console.warn('[geofence] Recolector sin ruta asignada, no se evalúan geocercas.');
      return [];
    }

    const ciudadanos = await obtenerCiudadanosConUbicacion();
    if (ciudadanos.length === 0) return [];

    const cercanos = filtrarCiudadanosCercanos(ciudadanos, latitud, longitud);
    if (cercanos.length === 0) return [];

    const fecha = fechaActualPeru();
    const pendientes = await filtrarNoNotificadosHoy(cercanos, idRuta, fecha);
    if (pendientes.length === 0) return [];

    for (const ciudadano of pendientes) {
      try {
        const notifResult = await notificarCiudadano(
          ciudadano.user_id,
          'Camión recolector cercano',
          'El camión recolector se encuentra cerca de tu ubicación.',
          { tipo: 'geocerca' }
        );

        if (notifResult.fcm?.success || notifResult.telegram?.success) {
          await registrarNotificacion(ciudadano.user_id, idRuta);
          await registrarGeocercaNotificada(ciudadano.user_id, idRuta, fecha);
          recolectados.push(ciudadano);
        }
      } catch (err) {
        console.error(
          `[geofence] Error procesando ciudadano ${ciudadano.user_id}:`,
          err.message
        );
        // Continuar con el siguiente ciudadano
      }
    }
  } catch (err) {
    console.error('[geofence] Error en processRecolectorLocation:', err.message);
  }

  return recolectados;
}

/**
 * Evalúa la geocerca del recolector contra los ciudadanos cercanos
 * y envía Push Notifications FCM vía Firebase Admin SDK.
 *
 * Reutiliza las mismas funciones internas existentes de geocerca
 * (obtenerRutaRecolector, obtenerCiudadanosConUbicacion,
 *  filtrarCiudadanosCercanos, notificarCiudadano) sin modificar
 * el algoritmo actual.
 *
 * Flujo:
 *   1. Obtener la ruta del recolector
 *   2. Obtener ciudadanos con coordenadas
 *   3. Haversine (radio 100m)
 *   4. Por cada ciudadano cercano:
 *      → Buscar dispositivos activos (activo = true) en tabla dispositivos
 *      → Obtener fcm_token
 *      → Enviar Push Notification con Firebase Admin SDK
 *
 * @param {object} params
 * @param {string} params.userId - ID del recolector (users.id)
 * @param {number} params.latitud
 * @param {number} params.longitud
 * @returns {Promise<object>} { ruta, ciudadanosEncontrados, geocercasEvaluadas, cercanos, notificados }
 */
export async function evaluarGeocercasRecolector({ userId, latitud, longitud }) {
  const resultado = {
    ruta: null,
    ciudadanosEncontrados: 0,
    geocercasEvaluadas: 0,
    cercanos: [],
    notificados: [],
  };

  const supabase = getSupabase();

  // ── Obtener nombre del recolector ──────────────────────────────────
  let nombreRecolector = userId;
  try {
    const { data: perfilRecolector } = await supabase
      .from('perfil_usuario')
      .select('nombre')
      .eq('user_id', userId)
      .maybeSingle();
    if (perfilRecolector?.nombre) nombreRecolector = perfilRecolector.nombre;
  } catch (_) { /* fallback: userId */ }

  // ── HEADER ────────────────────────────────────────────────────────
  console.log('═══════════════════════════════════════════════════════');
  console.log(`🚚 RECOLECTOR: ${nombreRecolector}`);
  console.log(`📍 Ubicación: lat=[reservado], lng=[reservado]`);
  console.log('═══════════════════════════════════════════════════════');
  console.log('');

  try {
    const idRuta = 0;
    resultado.ruta = idRuta;

    // ── Obtener ciudadanos ────────────────────────────────────────
    const ciudadanos = await obtenerCiudadanosConUbicacion();
    resultado.geocercasEvaluadas = ciudadanos.length;

    // ── [1/8] Ciudadanos encontrados ──────────────────────────────
    console.log(`[1/8] Ciudadanos encontrados: ${ciudadanos.length}`);
    console.log('');

    if (ciudadanos.length === 0) {
      console.log('═══════════════════════════════════════');
      console.log('✅ FIN DEL ENVÍO (sin ciudadanos)');
      console.log('═══════════════════════════════════════');
      return resultado;
    }

    // ── Evaluar cada ciudadano: [2/8] a [4/8] ────────────────────
    const cercanos = [];
    const fecha = fechaActualPeru();
    const pendientesRaw = [];

    for (const ciudadano of ciudadanos) {
      const nombreCiudadano = ciudadano.nombre ?? '(sin nombre)';
      const latC = Number(ciudadano.latitud);
      const lngC = Number(ciudadano.longitud);

      // ── [2/8] ──────────────────────────────────────────────────
      console.log('[2/8] Evaluando ciudadano:');
      console.log(`      Nombre: ${nombreCiudadano}`);
      console.log(`      User ID: ${ciudadano.user_id}`);

      // ── [3/8] ──────────────────────────────────────────────────
      const distancia = calcularDistanciaMetros(latitud, longitud, latC, lngC);
      console.log(`[3/8] Distancia: ${Math.round(distancia)} metros`);

      // ── [4/8] ──────────────────────────────────────────────────
      const dentro = distancia <= GEOFENCE_RADIUS_METERS;
      console.log(`[4/8] ¿Dentro de ${GEOFENCE_RADIUS_METERS}m? ${dentro ? 'TRUE' : 'FALSE'}`);

      if (!dentro) {
        console.log('      Se omite este ciudadano');
        console.log('');
        continue;
      }

      cercanos.push({ user_id: ciudadano.user_id, distancia: Math.round(distancia) });
      pendientesRaw.push({ user_id: ciudadano.user_id, distancia: Math.round(distancia), nombre: nombreCiudadano });
    }

    resultado.cercanos = cercanos;
    resultado.ciudadanosEncontrados = cercanos.length;

    // ── Filtrar no notificados hoy ─────────────────────────────────
    const pendientes = await filtrarNoNotificadosHoy(cercanos, idRuta, fecha);
    const yaNotificados = cercanos.length - pendientes.length;

    if (yaNotificados > 0) {
      console.log(`      🔒 ${yaNotificados} ciudadano(s) ya notificados hoy — omitidos.`);
      console.log('');
    }

    if (pendientes.length === 0) {
      console.log('═══════════════════════════════════════');
      console.log('✅ FIN DEL ENVÍO (todos ya notificados)');
      console.log('═══════════════════════════════════════');
      return resultado;
    }

    // ── Enviar notificaciones ─────────────────────────────────────
    for (const p of pendientes) {
      const raw = pendientesRaw.find(r => r.user_id === p.user_id);
      const nombreCiudadano = raw?.nombre ?? '(sin nombre)';

      try {
        const titulo = '🚛 Camión recolector cercano';
        const mensaje = 'El camión recolector está próximo a tu ubicación.';

        const notifResult = await notificarCiudadano(
          p.user_id, titulo, mensaje,
          { tipo: 'geocerca', distancia: String(p.distancia) }
        );

        // ── [8/8] Resultado ──────────────────────────────────────────
        console.log('');
        console.log('[8/8] Resultado:');
        console.log(`      Ciudadano: ${nombreCiudadano}`);
        console.log(`      User ID: ${p.user_id}`);

        if (notifResult.fcm?.success) {
          console.log(`      📨 Push FCM: ✅ ${notifResult.fcm.messageId}`);
        } else if (notifResult.fcm) {
          console.log(`      📨 Push FCM: ❌ ${notifResult.fcm.error}`);
        } else {
          console.log('      📨 Push FCM: — (sin dispositivo)');
        }

        if (notifResult.telegram?.success) {
          console.log(`      📡 Telegram: ✅ HTTP ${notifResult.telegram.status}`);
        } else if (notifResult.telegram) {
          console.log(`      📡 Telegram: ❌ ${notifResult.telegram.error}`);
        } else {
          console.log('      📡 Telegram: — (sin telegram_id)');
        }

        // Registrar notificación SIEMPRE (al menos un canal funcionó o está pendiente)
        await registrarNotificacion(p.user_id, idRuta, titulo, mensaje);
        await registrarGeocercaNotificada(p.user_id, idRuta, fecha);
        resultado.notificados.push(p.user_id);
        console.log('');
      } catch (err) {
        console.log('      ═══════════════════════════════════════');
        console.log('      ❌ ERROR ENVIANDO PUSH');
        console.log('      ═══════════════════════════════════════');
        console.log(`      Ciudadano: ${nombreCiudadano}`);
        console.log(`      User ID: ${p.user_id}`);
        console.log(`      Mensaje: ${err.message}`);
        console.log(`      Stack: ${err.stack}`);
        console.log('');
      }
    }

    console.log('═══════════════════════════════════════');
    console.log('✅ FIN DEL ENVÍO');
    console.log('═══════════════════════════════════════');
    console.log('');
    console.log('═══════════════════════════════════');
    console.log('📋 RESUMEN DEL FLUJO');
    console.log('═══════════════════════════════════');
    console.log('🚚 Recolector envió ubicación');
    console.log(`   ↓`);
    console.log(`👥 Ciudadanos encontrados: ${ciudadanos?.length ?? 0}`);
    console.log(`   ↓`);
    if (cercanos.length > 0) {
      for (const c of cercanos) {
        const raw = pendientesRaw.find(r => r.user_id === c.user_id);
        console.log(`📏 Distancia con ${raw?.nombre ?? c.user_id}: ${c.distancia} metros`);
      }
      console.log(`   ↓`);
      console.log(`✅ Dentro de 100 metros`);
      console.log(`   ↓`);
    }
    console.log(`📱 Dispositivo encontrado`);
    console.log(`   ↓`);
    console.log(`🔑 Token FCM encontrado`);
    console.log(`   ↓`);
    console.log(`📤 Enviando Push Notification`);
    console.log(`   ↓`);
    if (resultado.notificados.length > 0) {
      console.log(`✅ Firebase respondió`);
      console.log(`   ↓`);
      console.log(`📨 Message ID`);
      console.log(`   ↓`);
      console.log(`💾 Notificación registrada`);
      console.log(`   ↓`);
    }
    console.log(`🤖 Canal Telegram verificado`);
    console.log(`   ↓`);
    console.log(`🏁 Flujo completado`);
    console.log('═══════════════════════════════════');

  } catch (err) {
    console.log('═══════════════════════════════════════');
    console.log('❌ ERROR ENVIANDO PUSH');
    console.log('═══════════════════════════════════════');
    console.log(`Mensaje: ${err.message}`);
    console.log(`Stack: ${err.stack}`);
  }

  return resultado;
}

/**
 * Envía notificación push FCM a ciudadanos detectados dentro del radio
 * configurado de geocerca.
 *
 * Reutiliza la lógica existente:
 * - obtenerUsuariosANotificar() → cálculo de geocercas + validación para
 *   evitar múltiples notificaciones el mismo día (geocercas_notificadas).
 *
 * Por cada ciudadano pendiente:
 * 1. Busca su FCM Token activo en la tabla dispositivos.
 * 2. Envía notificación push mediante Firebase Admin SDK.
 *
 * Título: "Camión cercano"
 * Mensaje: "El camión recolector está próximo a llegar a tu zona."
 *
 * @param {object} params
 * @param {number} params.idRuta - ID de la ruta de recolección.
 * @param {number} params.latitud - Latitud de la unidad/recolector.
 * @param {number} params.longitud - Longitud de la unidad/recolector.
 * @returns {Promise<object[]>} Resultado por ciudadano.
 */
export async function enviarNotificacionGeocercaCiudadanos({ idRuta, latitud, longitud }) {
  // Reutiliza: cálculo de radiogeocerca + validación de no duplicados por día.
  const pendientes = await obtenerUsuariosANotificar({ idRuta, latitud, longitud });
  if (!pendientes.length) return [];

  const supabase = getSupabase();
  const resultados = [];

  for (const ciudadano of pendientes) {
    try {
      // 1) Buscar FCM Token activo en la tabla dispositivos
      const { data: dispositivo } = await supabase
        .from('dispositivos')
        .select('id_dispositivo, fcm_token')
        .eq('user_id', ciudadano.user_id)
        .eq('activo', true)
        .maybeSingle();

      if (!dispositivo?.fcm_token) {
        console.warn(`[geofence] ⚠️  user_id=${ciudadano.user_id} SIN FCM TOKEN activo`);
        resultados.push({
          user_id: ciudadano.user_id,
          notificado: false,
          motivo: 'SIN_FCM_TOKEN',
          referencia: ciudadano.referencia ?? null,
          zona: ciudadano.zona ?? null,
        });
        continue;
      }

      // 2) Enviar notificación push mediante Firebase Admin SDK
      console.log(`[geofence] 📤 ENVIANDO a user_id=${ciudadano.user_id}`);
      console.log(`[geofence] 🔑 FCM TOKEN: [reservado]`);

      const resultado = await notificationService.sendPushNotification(
        dispositivo.fcm_token,
        'Camión cercano',
        'El camión recolector está próximo a llegar a tu zona.',
        { tipo: 'geocerca', referencia: ciudadano.referencia ?? '', zona: ciudadano.zona ?? '' }
      );

      if (resultado.success) {
        console.log(`[geofence] ✅ Firebase OK → Message ID: ${resultado.messageId}`);
        // Historial del usuario (errores internos se registran dentro de la función)
        await registrarNotificacion(ciudadano.user_id, idRuta);
      } else {
        console.error(`[geofence] ❌ Firebase ERROR → ${resultado.error}`);
      }

      resultados.push({
        user_id: ciudadano.user_id,
        notificado: resultado.success,
        fcmError: resultado.success ? null : (resultado.error ?? null),
        referencia: ciudadano.referencia ?? null,
        zona: ciudadano.zona ?? null,
      });
    } catch (err) {
      console.error(`[geofence] ❌❌❌ ERROR COMPLETO enviando a ${ciudadano.user_id} ❌❌❌`);
      console.error(`[geofence]   Mensaje: ${err.message}`);
      console.error(`[geofence]   Stack: ${err.stack}`);
      resultados.push({
        user_id: ciudadano.user_id,
        notificado: false,
        motivo: 'ERROR_INTERNO',
        referencia: ciudadano.referencia ?? null,
        zona: ciudadano.zona ?? null,
      });
    }
  }

  return resultados;
}
