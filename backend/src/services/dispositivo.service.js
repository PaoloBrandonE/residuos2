import { getSupabase } from '../config/supabase.js';

const DISPOSITIVO_SELECT = 'id, user_id, fcm_token, plataforma, nombre_dispositivo, created_at, updated_at';

// SELECT correcto para el schema actual de la tabla dispositivos (basedatosact.txt)
const TOKEN_DISPOSITIVO_SELECT = `
  id_dispositivo,
  user_id,
  fcm_token,
  plataforma,
  modelo,
  version_app,
  activo,
  ultima_conexion,
  created_at
`;

function notFound() {
  const err = new Error('El dispositivo no fue encontrado.');
  err.code = 'NOT_FOUND';
  err.statusCode = 404;
  return err;
}

/**
 * Registra o actualiza el FCM token del usuario autenticado.
 * - Si el fcm_token ya existe (es único), se reasigna al usuario actual
 *   y se actualizan sus datos.
 * - Si el usuario ya tiene un dispositivo registrado, se actualiza su token.
 * - Si no existe ningún registro, se crea uno nuevo.
 * No permite registros duplicados.
 */
export async function registrarTokenDispositivo({
  userId,
  fcmToken,
  plataforma,
  modelo,
  versionApp,
}) {
  const supabase = getSupabase();
  const ahora = new Date().toISOString();

  // 1) Desactivar TODOS los dispositivos previos del usuario en esta plataforma.
  //    Esto evita que queden múltiples registros activos (tokens viejos)
  //    cuando Firebase renueva el token o el usuario reinstala la app.
  const { error: deactivateError } = await supabase
    .from('dispositivos')
    .update({ activo: false, ultima_conexion: ahora })
    .eq('user_id', userId)
    .eq('plataforma', plataforma)
    .eq('activo', true);

  if (deactivateError) {
    console.error('[dispositivo] Error al desactivar dispositivos previos:', deactivateError);
    throw deactivateError;
  }

  // 2) Insertar el nuevo token como activo.
  //    Si el fcm_token ya existe (colisión UNIQUE), se actualiza el user_id,
  //    plataforma, etc. y se reactiva (activo = true).
  const { data, error } = await supabase
    .from('dispositivos')
    .upsert(
      {
        user_id: userId,
        fcm_token: fcmToken,
        plataforma,
        modelo,
        version_app: versionApp,
        activo: true,
        ultima_conexion: ahora,
      },
      {
        onConflict: 'fcm_token',
        ignoreDuplicates: false,
      }
    )
    .select(TOKEN_DISPOSITIVO_SELECT)
    .single();

  if (error) throw error;

  console.log(`[dispositivo] ✅ Token registrado: user=${userId} platform=${plataforma} token=[reservado]...`);

  return data;
}

export async function upsertDispositivo({ userId, fcmToken, plataforma, nombreDispositivo }) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('dispositivos')
    .upsert(
      {
        user_id: userId,
        fcm_token: fcmToken,
        plataforma,
        nombre_dispositivo: nombreDispositivo,
        updated_at: new Date().toISOString(),
      },
      { onConflict: 'user_id,fcm_token' }
    )
    .select(DISPOSITIVO_SELECT)
    .single();

  if (error) throw error;
  return data;
}

export async function listDispositivosByUser(userId) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('dispositivos')
    .select(DISPOSITIVO_SELECT)
    .eq('user_id', userId)
    .order('updated_at', { ascending: false });

  if (error) throw error;
  return data;
}

export async function deleteDispositivo(id, userId) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('dispositivos')
    .delete()
    .eq('id', id)
    .eq('user_id', userId)
    .select('id')
    .maybeSingle();

  if (error) throw error;
  if (!data) throw notFound();
}
