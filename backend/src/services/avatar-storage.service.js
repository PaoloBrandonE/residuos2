import crypto from 'crypto';
import path from 'path';
import { config } from '../config/env.js';
import { getSupabase } from '../config/supabase.js';

function getBucketName() {
  if (!config.supabase.avataresBucket) {
    const err = new Error('El bucket de avatares no está configurado.');
    err.code = 'STORAGE_NOT_CONFIGURED';
    err.statusCode = 500;
    throw err;
  }
  return config.supabase.avataresBucket;
}

function storageError(message, cause) {
  const err = new Error(message);
  err.code = 'STORAGE_UPLOAD_FAILED';
  err.statusCode = 502;
  err.cause = cause;
  return err;
}

export async function removeAvatar(objectPath) {
  if (!objectPath) return;

  try {
    const { error } = await getSupabase().storage
      .from(getBucketName())
      .remove([objectPath]);

    if (error) console.error('No se pudo eliminar el avatar anterior:', error);
  } catch (err) {
    console.error('No se pudo eliminar el avatar anterior:', err);
  }
}

function getObjectPathFromPublicUrl(publicUrl) {
  if (!publicUrl) return null;

  try {
    const pathname = new URL(publicUrl).pathname;
    const prefix = `/storage/v1/object/public/${encodeURIComponent(getBucketName())}/`;
    return pathname.startsWith(prefix)
      ? decodeURIComponent(pathname.slice(prefix.length))
      : null;
  } catch {
    return null;
  }
}

export async function updateAvatar(userId, file) {
  const supabase = getSupabase();
  const bucketName = getBucketName();

  // Verificar que el perfil_usuario exista
  const { data: profile, error: profileError } = await supabase
    .from('perfil_usuario')
    .select('id_usuario, avatar_url')
    .eq('user_id', userId)
    .maybeSingle();

  if (profileError) throw profileError;
  if (!profile) {
    const err = new Error('El perfil del usuario no fue encontrado.');
    err.code = 'NOT_FOUND';
    err.statusCode = 404;
    throw err;
  }

  const objectPath = `${crypto.randomUUID()}${path.extname(file.originalname)}`;
  const { data: uploadData, error: uploadError } = await supabase.storage
    .from(bucketName)
    .upload(objectPath, file.buffer, { contentType: file.mimetype, upsert: false });

  if (uploadError || !uploadData?.path) {
    throw storageError('No se pudo subir el avatar.', uploadError);
  }

  const { data: publicUrlData } = supabase.storage
    .from(bucketName)
    .getPublicUrl(uploadData.path);

  if (!publicUrlData?.publicUrl) {
    await removeAvatar(uploadData.path);
    throw storageError('No se pudo obtener la URL pública del avatar.');
  }

  let updatedProfile;
  try {
    const { data, error } = await supabase
      .from('perfil_usuario')
      .update({ avatar_url: publicUrlData.publicUrl })
      .eq('user_id', userId)
      .select('avatar_url')
      .single();

    if (error) throw error;
    updatedProfile = data;

    // Mantener sincronizadas las dos fuentes que consumen clientes legados:
    // perfil_usuario es la fuente principal y users conserva el mismo valor.
    const { error: userError } = await supabase
      .from('users')
      .update({ avatar_url: publicUrlData.publicUrl })
      .eq('id', userId);

    if (userError) {
      await supabase
        .from('perfil_usuario')
        .update({ avatar_url: profile.avatar_url ?? null })
        .eq('user_id', userId);
      throw userError;
    }
  } catch (err) {
    await removeAvatar(uploadData.path);
    throw err;
  }

  const oldObjectPath = getObjectPathFromPublicUrl(profile.avatar_url);
  if (oldObjectPath && oldObjectPath !== uploadData.path) await removeAvatar(oldObjectPath);

  return updatedProfile;
}
