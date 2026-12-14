import * as dataService from '../services/data.service.js';
import { formatLegacyUsuario, formatUser, success } from '../utils/response.js';

export async function getUsuarios(req, res, next) {
  try {
    const rows = await dataService.listUsuarios();
    return success(res, { usuarios: rows.map(formatLegacyUsuario) });
  } catch (err) {
    next(err);
  }
}

export async function getUsuario(req, res, next) {
  try {
    const row = await dataService.getUsuarioById(req.params.id);
    if (!row) {
      const err = new Error('El recurso no fue encontrado.');
      err.code = 'NOT_FOUND';
      err.statusCode = 404;
      throw err;
    }
    return success(res, formatLegacyUsuario(row));
  } catch (err) {
    next(err);
  }
}

export async function disableUsuario(req, res, next) {
  try {
    const row = await dataService.updateUsuarioEstado(req.params.id, false);
    return success(res, formatLegacyUsuario(row));
  } catch (err) {
    next(err);
  }
}

export async function enableUsuario(req, res, next) {
  try {
    const row = await dataService.updateUsuarioEstado(req.params.id, true);
    return success(res, formatLegacyUsuario(row));
  } catch (err) {
    next(err);
  }
}

export async function updateUsuario(req, res, next) {
  try {
    const row = await dataService.updateUsuario(req.params.id, req.body ?? {});
    return success(res, formatLegacyUsuario(row));
  } catch (err) {
    next(err);
  }
}

export async function getRoles(req, res, next) {
  try {
    const rows = await dataService.listRoles();
    return success(res, {
      roles: rows.map((r) => ({ idRol: r.id_rol, nombre: r.nombre })),
    });
  } catch (err) {
    next(err);
  }
}

export async function getZonas(req, res, next) {
  try {
    const rows = await dataService.listZonas();
    return success(res, {
      zonas: rows.map((z) => ({
        idZona: z.id_zona,
        nombre: z.nombre,
        descripcion: z.descripcion ?? null,
      })),
    });
  } catch (err) {
    next(err);
  }
}

export async function getRutas(req, res, next) {
  try {
    const rows = await dataService.listRutas();
    return success(res, {
      rutas: rows.map((r) => ({
        idRuta: r.id_ruta,
        nombre: r.nombre,
        descripcion: r.descripcion ?? null,
        estado: r.estado,
        zona: r.zona
          ? { idZona: r.zona.id_zona, nombre: r.zona.nombre }
          : null,
      })),
    });
  } catch (err) {
    next(err);
  }
}

export async function getRuta(req, res, next) {
  try {
    const row = await dataService.getRutaById(req.params.id);
    if (!row) {
      const err = new Error('El recurso no fue encontrado.');
      err.code = 'NOT_FOUND';
      err.statusCode = 404;
      throw err;
    }

    return success(res, {
      idRuta: row.id_ruta,
      nombre: row.nombre,
      descripcion: row.descripcion ?? null,
      estado: row.estado,
      zona: row.zona
        ? { idZona: row.zona.id_zona, nombre: row.zona.nombre }
        : null,
      puntos: (row.ruta_puntos ?? [])
        .sort((a, b) => a.orden_recorrido - b.orden_recorrido)
        .map((p) => ({
          idPunto: p.id_punto,
          latitud: p.latitud,
          longitud: p.longitud,
          ordenRecorrido: p.orden_recorrido,
        })),
      horarios: (row.horarios ?? []).map((h) => ({
        idHorario: h.id_horario,
        diaSemana: h.dia_semana,
        horaInicio: h.hora_inicio,
        horaFin: h.hora_fin,
      })),
    });
  } catch (err) {
    next(err);
  }
}

export async function getHorarios(_req, res, next) {
  try {
    const rows = await dataService.listHorarios();
    const horarios = rows.map((h) => {
      // La ruta viene como objeto anidado de Supabase
      const rutaObj = Array.isArray(h.ruta) ? h.ruta[0] : h.ruta;
      const zona = rutaObj?.zona ? (Array.isArray(rutaObj.zona) ? rutaObj.zona[0] : rutaObj.zona) : null;
      const puntosRaw = rutaObj?.ruta_puntos ?? [];
      const puntos = Array.isArray(puntosRaw) ? puntosRaw : [puntosRaw];
      const primeraRef = puntos.length > 0 ? (puntos[0].referencia ?? puntos[0].descripcion ?? null) : null;

      return {
        idHorario: h.id_horario,
        diaSemana: h.dia_semana,
        horaInicio: h.hora_inicio,
        horaFin: h.hora_fin,
        ruta: rutaObj ? {
          idRuta: rutaObj.id_ruta,
          nombre: rutaObj.nombre,
          estado: rutaObj.estado,
          zona: zona ? { idZona: zona.id_zona, nombre: zona.nombre } : null,
          cantidadPuntos: puntos.length,
          referencia: primeraRef,
        } : null,
      };
    });
    return success(res, { horarios });
  } catch (err) {
    next(err);
  }
}

export async function getAuthUsers(req, res, next) {
  try {
    const rows = await dataService.listAuthUsers();
    return success(res, { users: rows.map(formatUser) });
  } catch (err) {
    next(err);
  }
}

export async function updateAuthUser(req, res, next) {
  try {
    const row = await dataService.updateAuthUser(req.params.id, req.body ?? {});
    return success(res, formatUser(row));
  } catch (err) {
    next(err);
  }
}

export async function updateAuthUserStatus(req, res, next) {
  try {
    const { activo } = req.body;
    if (typeof activo !== 'boolean') {
      const err = new Error('Solicitud inválida. Por favor, verifica tus datos.');
      err.code = 'BAD_REQUEST';
      err.statusCode = 400;
      err.isValidation = true;
      throw err;
    }

    const row = await dataService.updateAuthUserStatus(req.params.id, activo);
    return success(res, formatUser(row));
  } catch (err) {
    next(err);
  }
}
