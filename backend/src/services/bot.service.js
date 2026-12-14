import { getSupabase } from '../config/supabase.js';

function notFound(message) {
  const err = new Error(message);
  err.code = 'NOT_FOUND';
  err.statusCode = 404;
  return err;
}

function formatHora(hora) {
  return typeof hora === 'string' ? hora.slice(0, 5) : hora;
}

function crearMensajeTelegram(zona, lugar, rutas) {
  const detalleRutas = rutas
    .map((ruta) => {
      const horarios = ruta.horarios.length
        ? ruta.horarios
            .map((horario) => `${horario.diaSemana}: ${horario.horaInicio} - ${horario.horaFin}`)
            .join('\n')
        : 'Sin horarios registrados.';

      return `🗑️ *${ruta.nombre}*\n📍 ${ruta.referencia}\n${horarios}`;
    })
    .join('\n\n');

  return `Horarios de recolección para *${lugar}* (${zona}):\n\n${detalleRutas}`;
}

export async function buscarHorarios({ zona, lugar }) {
  const supabase = getSupabase();
  const nombreZona = zona.trim();
  const referencia = lugar.trim();

  const { data: zonaEncontrada, error: zonaError } = await supabase
    .from('zonas')
    .select('id_zona, nombre')
    .ilike('nombre', nombreZona)
    .maybeSingle();

  if (zonaError) throw zonaError;
  if (!zonaEncontrada) {
    throw notFound(`No se encontró la zona "${nombreZona}".`);
  }

  const { data: puntos, error: puntosError } = await supabase
    .from('ruta_puntos')
    .select(`
      id_punto,
      id_ruta,
      referencia,
      rutas!inner(id_ruta, nombre, id_zona)
    `)
    .eq('rutas.id_zona', zonaEncontrada.id_zona)
    .ilike('referencia', `%${referencia}%`)
    .order('orden_recorrido')
    .limit(20);

  if (puntosError) throw puntosError;
  if (!puntos?.length) {
    throw notFound(`No se encontraron rutas para "${referencia}" en la zona "${zonaEncontrada.nombre}".`);
  }

  const idsRuta = [...new Set(puntos.map((punto) => punto.id_ruta))];
  const { data: horarios, error: horariosError } = await supabase
    .from('horarios')
    .select('id_horario, id_ruta, dia_semana, hora_inicio, hora_fin')
    .in('id_ruta', idsRuta)
    .order('dia_semana')
    .order('hora_inicio');

  if (horariosError) throw horariosError;

  const horariosPorRuta = new Map();
  for (const horario of horarios ?? []) {
    const items = horariosPorRuta.get(horario.id_ruta) ?? [];
    items.push({
      diaSemana: horario.dia_semana,
      horaInicio: formatHora(horario.hora_inicio),
      horaFin: formatHora(horario.hora_fin),
    });
    horariosPorRuta.set(horario.id_ruta, items);
  }

  const rutas = idsRuta.map((idRuta) => {
    const punto = puntos.find((item) => item.id_ruta === idRuta);
    return {
      idRuta,
      nombre: punto.rutas.nombre,
      referencia: punto.referencia,
      horarios: horariosPorRuta.get(idRuta) ?? [],
    };
  });

  return {
    mensaje: crearMensajeTelegram(zonaEncontrada.nombre, referencia, rutas),
    zona: zonaEncontrada.nombre,
    lugar: referencia,
    rutas,
  };
}
