import crypto from 'crypto';
import path from 'path';
import { config } from '../config/env.js';
import { getSupabase } from '../config/supabase.js';

function getBucketName() {
  const bucketName = config.supabase.reportesBucket;
  if (!bucketName) {
    const err = new Error('El bucket de reportes no está configurado.');
    err.code = 'STORAGE_NOT_CONFIGURED';
    err.statusCode = 500;
    throw err;
  }
  return bucketName;
}

function storageError(message, cause) {
  const err = new Error(message);
  err.code = 'STORAGE_UPLOAD_FAILED';
  err.statusCode = 502;
  err.cause = cause;
  return err;
}

/**
 * Sube una foto de reporte y devuelve su URL pública y ruta en Storage.
 * @param {Express.Multer.File} file
 */
export async function uploadReporteFoto(file) {
  const bucketName = getBucketName();
  const extension = path.extname(file.originalname);
  const objectPath = `${crypto.randomUUID()}${extension}`;
  const supabase = getSupabase();

  const { data, error } = await supabase.storage
    .from(bucketName)
    .upload(objectPath, file.buffer, {
      contentType: file.mimetype,
      upsert: false,
    });

  if (error || !data?.path) {
    throw storageError('No se pudo subir la imagen del reporte.', error);
  }

  const { data: publicUrlData } = supabase.storage
    .from(bucketName)
    .getPublicUrl(data.path);

  if (!publicUrlData?.publicUrl) {
    await removeReporteFoto(data.path);
    throw storageError('No se pudo obtener la URL pública de la imagen.');
  }

  return { path: data.path, publicUrl: publicUrlData.publicUrl };
}

/** Elimina un objeto de Storage. Es seguro usarlo durante la compensación. */
export async function removeReporteFoto(objectPath) {
  if (!objectPath) return;

  const supabase = getSupabase();
  const { error } = await supabase.storage
    .from(getBucketName())
    .remove([objectPath]);

  if (error) {
    console.error('No se pudo eliminar la imagen de reporte en Storage:', error);
  }
}
