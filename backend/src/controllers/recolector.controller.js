import * as recolectorService from '../services/recolector.service.js';
import { success } from '../utils/response.js';

export async function listarRecolectoresConUbicacion(_req, res, next) {
  try {
    const recolectores = await recolectorService.listarRecolectoresConUbicacion();
    return success(res, { recolectores, total: recolectores.length });
  } catch (err) {
    next(err);
  }
}

export async function registrarUbicacion(req, res, next) {
  const { id: userId, email, rol } = req.user ?? {};
  const { latitud, longitud } = req.body ?? {};

  console.log('[ubicacion] ➡️  Petición recibida.');
  console.log(`  👤 Usuario autenticado: ${userId} ([reservado]) — rol: ${rol}`);
  console.log(`  📍 Coordenadas recibidas: lat=[reservado], lng=[reservado]`);

  try {
    const ubicacion = await recolectorService.guardarUbicacion(userId, req.body);
    console.log(`  ✅ Ubicación guardada correctamente en ubicaciones_recolector.`);
    console.log(`     user_id=${ubicacion?.user_id ?? userId}`);
    console.log(`     latitud=[reservado]`);
    console.log(`     longitud=[reservado]`);
    console.log(`     updated_at=${ubicacion?.updated_at ?? new Date().toISOString()}`);
    return success(res, { ubicacion });
  } catch (err) {
    console.error('[ubicacion] ❌ Error al guardar la ubicación:', err?.message ?? err);
    next(err);
  }
}
