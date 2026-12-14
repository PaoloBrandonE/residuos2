import { getSupabase } from '../config/supabase.js';

// SELECT común para perfil_usuario con JOIN de users y roles
const USUARIO_SELECT = `*, users!inner ( id, email, activo, rol_id, roles!inner(id_rol, nombre) )`;

// Campos editables en tabla perfil_usuario (no incluir id_rol aquí)
const USUARIO_EDITABLE_FIELDS = [
  'nombre',
  'primer_apellido',
  'segundo_apellido',
  'telefono',
  'direccion',
  'latitud',
  'longitud',
  'id_zona',
];

function notFound(message) {
  const err = new Error(message);
  err.code = 'NOT_FOUND';
  err.statusCode = 404;
  return err;
}

export async function listUsuarios() {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('perfil_usuario')
    .select(USUARIO_SELECT)
    .order('nombre');

  if (error) throw error;
  return data;
}

export async function getUsuarioById(id) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('perfil_usuario')
    .select(USUARIO_SELECT)
    .eq('id_usuario', id)
    .maybeSingle();

  if (error) throw error;
  return data;
}

export async function updateUsuario(id, cambios) {
  const payload = {};

  for (const field of USUARIO_EDITABLE_FIELDS) {
    if (Object.prototype.hasOwnProperty.call(cambios, field)) {
      payload[field] = cambios[field];
    }
  }

  if (Object.keys(payload).length === 0) {
    const err = new Error('No enviaste ningún campo válido para actualizar.');
    err.code = 'BAD_REQUEST';
    err.statusCode = 400;
    err.isValidation = true;
    throw err;
  }

  const supabase = getSupabase();
  const { data: usuario, error: errorUsuario } = await supabase
    .from('perfil_usuario')
    .select('user_id')
    .eq('id_usuario', id)
    .maybeSingle();

  if (errorUsuario) throw errorUsuario;
  if (!usuario) throw notFound('El usuario no fue encontrado.');

  if (Object.keys(payload).length > 0) {
    const { error: errorUpdate } = await supabase
      .from('perfil_usuario')
      .update(payload)
      .eq('id_usuario', id);

    if (errorUpdate) throw errorUpdate;
  }

  const { data, error } = await supabase
    .from('perfil_usuario')
    .select(USUARIO_SELECT)
    .eq('id_usuario', id)
    .maybeSingle();

  if (error) throw error;
  return data;
}

export async function updateUsuarioEstado(id, activo) {
  const supabase = getSupabase();
  const { data: existing, error: findError } = await supabase
    .from('perfil_usuario')
    .select('id_usuario, estado')
    .eq('id_usuario', id)
    .maybeSingle();

  if (findError) throw findError;
  if (!existing) throw notFound('El usuario no fue encontrado.');

  const { error } = await supabase
    .from('perfil_usuario')
    .update({ estado: activo })
    .eq('id_usuario', id);

  if (error) throw error;

  const { data } = await supabase
    .from('perfil_usuario')
    .select(USUARIO_SELECT)
    .eq('id_usuario', id)
    .maybeSingle();

  return data;
}

export async function listRoles() {
  const supabase = getSupabase();
  const { data, error } = await supabase.from('roles').select('*').order('id_rol');
  if (error) throw error;
  return data;
}

export async function listZonas() {
  const supabase = getSupabase();
  const { data, error } = await supabase.from('zonas').select('*').order('id_zona');
  if (error) throw error;
  return data;
}

export async function listRutas() {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('rutas')
    .select(`
      id_ruta,
      nombre,
      descripcion,
      estado,
      zona:zonas(id_zona, nombre)
    `)
    .order('id_ruta');

  if (error) throw error;
  return data;
}

export async function getRutaById(id) {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('rutas')
    .select(`
      id_ruta,
      nombre,
      descripcion,
      estado,
      zona:zonas(id_zona, nombre),
      ruta_puntos(id_punto, latitud, longitud, orden_recorrido),
      horarios(id_horario, dia_semana, hora_inicio, hora_fin)
    `)
    .eq('id_ruta', id)
    .maybeSingle();

  if (error) throw error;
  return data;
}

/**
 * Lista todos los horarios con JOIN a rutas, zonas y ruta_puntos.
 * Un solo query que resuelve toda la información necesaria para la tabla de horarios.
 */
export async function listHorarios() {
  const supabase = getSupabase();
  const { data, error } = await supabase
    .from('horarios')
    .select(`
      id_horario,
      dia_semana,
      hora_inicio,
      hora_fin,
      ruta:rutas(
        id_ruta,
        nombre,
        descripcion,
        estado,
        zona:zonas(id_zona, nombre),
        ruta_puntos(id_punto, descripcion, referencia, orden_recorrido)
      )
    `)
    .order('dia_semana')
    .order('hora_inicio');

  if (error) throw error;
  return data;
}

export async function listAuthUsers() {
  const supabase = getSupabase();

  const { data, error } = await supabase
    .from('users')
    .select(`
      id,
      email,
      activo,
      created_at,
      ultimo_login,
      rol_id,
      roles!inner(id_rol, nombre)
    `)
    .order('created_at', { ascending: false });

  if (error) throw error;

  const withProfiles = await Promise.all(
    (data ?? []).map(async (user) => {
      const { data: profile } = await supabase
        .from('perfil_usuario')
        .select('avatar_url')
        .eq('user_id', user.id)
        .maybeSingle();

      return { ...user, avatar_url: profile?.avatar_url ?? null };
    })
  );

  return withProfiles;
}

const AUTH_USER_EDITABLE_FIELDS = ['rol_id'];
const ROLES_VALIDOS = ['Root', 'Administrador Municipalidad', 'Recolector', 'Ciudadano'];

export async function updateAuthUser(id, cambios) {
  const payload = {};

  if (Object.prototype.hasOwnProperty.call(cambios, 'rol')) {
    const rol = cambios.rol;
    if (!ROLES_VALIDOS.includes(rol)) {
      const err = new Error(`Rol inválido. Usa: ${ROLES_VALIDOS.join(', ')}`);
      err.code = 'INVALID_ROL';
      err.statusCode = 400;
      err.isValidation = true;
      throw err;
    }

    const supabase = getSupabase();
    const { data: roleData, error: roleError } = await supabase
      .from('roles')
      .select('id_rol')
      .eq('nombre', rol)
      .maybeSingle();

    if (roleError) throw roleError;
    if (!roleData) throw new Error(`El rol "${rol}" no existe en el sistema.`);

    payload['rol_id'] = roleData.id_rol;
  }

  for (const field of AUTH_USER_EDITABLE_FIELDS) {
    if (Object.prototype.hasOwnProperty.call(cambios, field)) {
      payload[field] = cambios[field];
    }
  }

  if (Object.keys(payload).length === 0) {
    const err = new Error('No enviaste ningún campo válido para actualizar.');
    err.code = 'BAD_REQUEST';
    err.statusCode = 400;
    err.isValidation = true;
    throw err;
  }

  const supabase = getSupabase();

  const { data: existing } = await supabase
    .from('users')
    .select('id')
    .eq('id', id)
    .maybeSingle();

  if (!existing) throw notFound('El usuario no fue encontrado.');

  const { error } = await supabase
    .from('users')
    .update(payload)
    .eq('id', id);

  if (error) throw error;

  const { data, error: getError } = await supabase
    .from('users')
    .select('id, email, activo, rol_id, created_at, ultimo_login, roles!inner(id_rol, nombre)')
    .eq('id', id)
    .maybeSingle();

  if (getError) throw getError;

  const { data: profile } = await supabase
    .from('perfil_usuario')
    .select('avatar_url')
    .eq('user_id', data.id)
    .maybeSingle();

  return { ...data, avatar_url: profile?.avatar_url ?? null };
}

export async function updateAuthUserStatus(id, activo) {
  const supabase = getSupabase();

  const { data: existing } = await supabase
    .from('users')
    .select('id')
    .eq('id', id)
    .maybeSingle();

  if (!existing) throw notFound('El usuario no fue encontrado.');

  const { error } = await supabase
    .from('users')
    .update({ activo })
    .eq('id', id);

  if (error) throw error;

  const { data } = await supabase
    .from('users')
    .select('id, email, activo, rol_id, created_at, ultimo_login, roles!inner(id_rol, nombre)')
    .eq('id', id)
    .maybeSingle();

  return data;
}