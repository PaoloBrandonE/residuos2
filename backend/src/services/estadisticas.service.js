import { getSupabase } from '../config/supabase.js';

function mesesRecientes(n) {
  const ahora = new Date();
  return Array.from({ length: n }, (_, index) => {
    const fecha = new Date(ahora.getFullYear(), ahora.getMonth() - (n - 1 - index), 1);
    return { year: fecha.getFullYear(), month: fecha.getMonth(), mes: fecha.toLocaleDateString('es-PE', { month: 'short' }), total: 0 };
  });
}

function agruparPorMes(filas, campo, n = 6) {
  const buckets = mesesRecientes(n);
  for (const fila of filas ?? []) {
    const fecha = new Date(fila[campo]);
    const bucket = buckets.find((item) => item.year === fecha.getFullYear() && item.month === fecha.getMonth());
    if (bucket) bucket.total += 1;
  }
  return buckets.map(({ mes, total }) => ({ mes, total }));
}

export async function getEstadisticasUsuarios() {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('perfil_usuario')
    .select('estado, fecha_registro, users!inner(activo, roles!inner(nombre)), zonas(nombre)');
  if (error) throw error;

  const porRol = {};
  const porZona = {};
  let activos = 0;
  for (const perfil of data ?? []) {
    const roles = Array.isArray(perfil.users?.roles) ? perfil.users.roles[0] : perfil.users?.roles;
    const rol = roles?.nombre ?? 'Sin rol';
    const zona = perfil.zonas?.nombre ?? 'Sin zona';
    porRol[rol] = (porRol[rol] ?? 0) + 1;
    porZona[zona] = (porZona[zona] ?? 0) + 1;
    if (perfil.estado && perfil.users?.activo) activos += 1;
  }
  return {
    usuarios: {
      total: (data ?? []).length, activos, inactivos: (data ?? []).length - activos,
      porRol: Object.entries(porRol).map(([nombre, total]) => ({ nombre, total })),
      porZona: Object.entries(porZona).map(([nombre, total]) => ({ nombre, total })),
      registrosPorMes: agruparPorMes(data, 'fecha_registro'),
    },
  };
}

export async function getEstadisticasRutas() {
  const { data, error } = await getSupabase()
    .from('rutas')
    .select('id_ruta, nombre, estado, zonas(nombre), ruta_puntos(id_punto)');
  if (error) throw error;
  const porZona = {};
  let activas = 0;
  let puntos = 0;
  const detalle = (data ?? []).map((ruta) => {
    const zona = ruta.zonas?.nombre ?? 'Sin zona';
    porZona[zona] = (porZona[zona] ?? 0) + 1;
    if (ruta.estado) activas += 1;
    const numPuntos = ruta.ruta_puntos?.length ?? 0;
    puntos += numPuntos;
    return { idRuta: ruta.id_ruta, nombre: ruta.nombre, estado: ruta.estado, zona, numPuntos };
  });
  return { total: detalle.length, activas, inactivas: detalle.length - activas,
    promedioPuntosPorRuta: detalle.isEmpty ? 0 : Number((puntos / detalle.length).toFixed(1)),
    porZona: Object.entries(porZona).map(([nombre, total]) => ({ nombre, total })), detalle };
}

export async function getEstadisticasResiduos({ desde, hasta } = {}) {
  let query = getSupabase().from('reportes').select('created_at, tipo:tipo_reporte_id(nombre), estado:estado_id(nombre), zona:id_zona(nombre)');
  if (desde) query = query.gte('created_at', desde);
  if (hasta) query = query.lte('created_at', hasta);
  const { data, error } = await query;
  if (error) throw error;
  const porTipo = {};
  const porEstado = {};
  for (const reporte of data ?? []) {
    const tipo = reporte.tipo?.nombre ?? 'Sin tipo';
    const estado = reporte.estado?.nombre ?? 'Sin estado';
    porTipo[tipo] = (porTipo[tipo] ?? 0) + 1;
    porEstado[estado] = (porEstado[estado] ?? 0) + 1;
  }
  // El esquema actual no guarda peso recolectado; se reportan cero kg de manera
  // explícita y se muestran conteos reales de incidencias por tipo.
  return { totalKg: 0, totalRecolecciones: 0,
    porTipo: Object.entries(porTipo).map(([tipo, total]) => ({ tipo, total })),
    porMes: agruparPorMes(data, 'created_at', 7).map((item) => ({ mes: item.mes, kg: 0, total: item.total })),
    reportesCiudadanos: { total: (data ?? []).length,
      porEstado: Object.entries(porEstado).map(([nombre, total]) => ({ nombre, total })) } };
}

export async function getEstadisticasAlertas() {
  const { data, error } = await getSupabase()
    .from('notificaciones')
    .select('tipo, estado, leida, created_at');
  if (error) throw error;
  const hoy = new Date().toISOString().slice(0, 10);
  const porTipo = {};
  let sinLeer = 0;
  let hoyTotal = 0;
  for (const alerta of data ?? []) {
    const tipo = alerta.tipo ?? 'General';
    porTipo[tipo] = (porTipo[tipo] ?? 0) + 1;
    if (!alerta.leida) sinLeer += 1;
    if (alerta.created_at?.slice(0, 10) === hoy) hoyTotal += 1;
  }
  return { total: (data ?? []).length, sinLeer, hoy: hoyTotal,
    porTipo: Object.entries(porTipo).map(([nombre, total]) => ({ nombre, total })),
    porMes: agruparPorMes(data, 'created_at') };
}
