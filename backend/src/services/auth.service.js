import { getSupabase } from '../config/supabase.js';
import { updateAvatar as updateAvatarInStorage } from './avatar-storage.service.js';
import { hashPassword, verifyPassword } from '../utils/password.js';
import {
  generateAccessToken,
  generateRefreshToken,
  getRefreshTokenExpiry,
  hashToken,
  validation,
  verifyToken,
} from '../utils/jwt.js';

function authError(message, code) {
  const err = new Error(message);
  err.code = code;
  return err;
}

export async function logLoginAttempt({ email, success, userId, ipAddress, userAgent, errorMessage }) {
  try {
    const supabase = getSupabase();
    await supabase.from('login_audit').insert({
      email,
      user_id: userId ?? null,
      ip_address: ipAddress ?? null,
      user_agent: userAgent ?? null,
      success,
      error_message: errorMessage ?? null,
    });
  } catch (err) {
    console.error('[audit] Error registrando login:', err.message);
  }
}

async function getUserByEmail(email) {
  const supabase = getSupabase();

  // SELECT users con rol_id, JOIN roles para obtener nombre del rol
  // avatar_url se obtiene desde perfil_usuario, no desde users
  const { data, error: dbError } = await supabase
    .from('users')
    .select(`
      id,
      email,
      password_hash,
      activo,
      rol_id,
      created_at,
      updated_at,
      ultimo_login,
      roles!inner(id_rol, nombre)
    `)
    .eq('email', email)
    .maybeSingle();

  if (dbError) throw dbError;

  // Obtener datos del perfil (avatar_url, nombre, id_zona, etc.)
  if (data) {
    const { data: profile } = await supabase
      .from('perfil_usuario')
      .select('*')
      .eq('user_id', data.id)
      .maybeSingle();

    return {
      ...data,
      nombre: profile?.nombre ?? null,
      avatar_url: profile?.avatar_url ?? null,
      id_zona: profile?.id_zona ?? null,
      primer_apellido: profile?.primer_apellido ?? null,
      segundo_apellido: profile?.segundo_apellido ?? null,
      telefono: profile?.telefono ?? null,
      direccion: profile?.direccion ?? null,
      latitud: profile?.latitud ?? null,
      longitud: profile?.longitud ?? null,
    };
  }

  return data;
}

async function getUserById(userId) {
  const supabase = getSupabase();

  // SELECT users con rol_id, JOIN roles para obtener nombre del rol
  // avatar_url se obtiene desde perfil_usuario
  const { data, error: dbError } = await supabase
    .from('users')
    .select(`
      id,
      email,
      password_hash,
      activo,
      rol_id,
      created_at,
      updated_at,
      ultimo_login,
      roles!inner(id_rol, nombre)
    `)
    .eq('id', userId)
    .maybeSingle();

  if (dbError) throw dbError;

  // Obtener datos del perfil (avatar_url, nombre, id_zona, etc.)
  if (data) {
    const { data: profile } = await supabase
      .from('perfil_usuario')
      .select('*')
      .eq('user_id', data.id)
      .maybeSingle();

    return {
      ...data,
      nombre: profile?.nombre ?? null,
      avatar_url: profile?.avatar_url ?? null,
      id_zona: profile?.id_zona ?? null,
      primer_apellido: profile?.primer_apellido ?? null,
      segundo_apellido: profile?.segundo_apellido ?? null,
      telefono: profile?.telefono ?? null,
      direccion: profile?.direccion ?? null,
      latitud: profile?.latitud ?? null,
      longitud: profile?.longitud ?? null,
    };
  }

  return data;
}

async function saveRefreshToken(userId, refreshToken) {
  const supabase = getSupabase();
  const tokenHash = hashToken(refreshToken);
  const expiresAt = getRefreshTokenExpiry();

  const { error: dbError } = await supabase.from('refresh_tokens').insert({
    user_id: userId,
    token_hash: tokenHash,
    expires_at: expiresAt.toISOString(),
  });

  if (dbError) throw dbError;
  return tokenHash;
}

async function updateLastLogin(userId) {
  const supabase = getSupabase();
  await supabase
    .from('users')
    .update({ ultimo_login: new Date().toISOString(), updated_at: new Date().toISOString() })
    .eq('id', userId);
}

export async function signup({
  email,
  password,
  nombre,
  rol = 'Ciudadano',
  primerApellido,
  segundoApellido,
  direccion,
  latitud,
  longitud,
  idZona,
}) {
  const validatedEmail = validation.validateEmail(email);
  validation.validatePassword(password);
  const validatedName = validation.validateName(nombre);
  const validatedRole = validation.validateRole(rol);

  const existing = await getUserByEmail(validatedEmail);
  if (existing) {
    throw authError('Este email ya está registrado. Intenta iniciar sesión.', 'EMAIL_EXISTS');
  }

  const passwordHash = await hashPassword(password);
  const supabase = getSupabase();

  // Obtener rol_id de la tabla roles usando el nombre del rol
  const { data: roleData, error: roleError } = await supabase
    .from('roles')
    .select('id_rol')
    .eq('nombre', validatedRole)
    .maybeSingle();

  if (roleError) throw roleError;
  if (!roleData) {
    throw authError('El rol especificado no existe.', 'INVALID_ROLE');
  }

  // Insertar en tabla users con rol_id (INT FK)
  const { data, error: dbError } = await supabase
    .from('users')
    .insert({
      email: validatedEmail,
      password_hash: passwordHash,
      rol_id: roleData.id_rol,
      activo: true,
    })
    .select()
    .single();

  if (dbError) {
    if (dbError.code === '23505') {
      throw authError('Este email ya está registrado. Intenta iniciar sesión.', 'EMAIL_EXISTS');
    }
    throw dbError;
  }

  // Construir payload del perfil con TODOS los campos del formulario.
  // Columnas según basedatosact.txt (tabla perfil_usuario).
  const perfilPayload = {
    nombre: validatedName,
    user_id: data.id,
    estado: true,
    fecha_registro: new Date().toISOString(),
  };

  if (primerApellido) perfilPayload.primer_apellido = String(primerApellido).trim();
  if (segundoApellido) perfilPayload.segundo_apellido = String(segundoApellido).trim();
  if (direccion) perfilPayload.direccion = String(direccion).trim();
  if (latitud !== undefined && latitud !== null) perfilPayload.latitud = Number(latitud);
  if (longitud !== undefined && longitud !== null) perfilPayload.longitud = Number(longitud);
  if (idZona !== undefined && idZona !== null) perfilPayload.id_zona = Number(idZona);

  // Crear perfil_usuario asociado (todos los datos del formulario)
  const { error: profileError } = await supabase
    .from('perfil_usuario')
    .insert(perfilPayload);

  if (profileError) throw profileError;

  // Retornar con rol (nombre) para compatibilidad frontend
  // e incluir los datos del perfil para confirmar persistencia.
  return {
    ...data,
    rol_id: data.rol_id,
    rol: validatedRole,
    nombre: validatedName,
    primer_apellido: perfilPayload.primer_apellido ?? null,
    segundo_apellido: perfilPayload.segundo_apellido ?? null,
    direccion: perfilPayload.direccion ?? null,
    latitud: perfilPayload.latitud ?? null,
    longitud: perfilPayload.longitud ?? null,
    id_zona: perfilPayload.id_zona ?? null,
  };
}

export async function login({ email, password, ipAddress, userAgent }) {
  const validatedEmail = validation.validateEmail(email);

  if (!password || !password.trim()) {
    throw validationError('La contraseña no puede estar vacía.', 'PASSWORD_EMPTY');
  }

  const user = await getUserByEmail(validatedEmail);

  if (!user) {
    await logLoginAttempt({
      email: validatedEmail,
      success: false,
      ipAddress,
      userAgent,
      errorMessage: 'Usuario no encontrado',
    });
    throw authError(
      'Credenciales inválidas. Por favor, verifica tu email y contraseña.',
      'INVALID_CREDENTIALS'
    );
  }

  if (!user.activo) {
    await logLoginAttempt({
      email: validatedEmail,
      success: false,
      userId: user.id,
      ipAddress,
      userAgent,
      errorMessage: 'Usuario inactivo',
    });
    throw authError('Tu cuenta ha sido desactivada. Contacta al administrador.', 'USER_INACTIVE');
  }

  const passwordValid = await verifyPassword(password, user.password_hash);

  if (!passwordValid) {
    await logLoginAttempt({
      email: validatedEmail,
      success: false,
      userId: user.id,
      ipAddress,
      userAgent,
      errorMessage: 'Contraseña incorrecta',
    });
    throw authError(
      'Credenciales inválidas. Por favor, verifica tu email y contraseña.',
      'INVALID_CREDENTIALS'
    );
  }

  // Extraer rol nombre desde la relación roles (user.roles → [{ id_rol, nombre }])
  // ⚠️ `user.rol` NO existe: getUserByEmail() devuelve `user.roles` (JOIN).
  let rolNombre = 'Ciudadano';
  if (user.roles) {
    const roleData = Array.isArray(user.roles) ? user.roles[0] : user.roles;
    if (roleData?.nombre) {
      rolNombre = roleData.nombre;
    }
  }

  // Token ahora incluye rol_id (INT) y rol (nombre correcto)
  const accessToken = generateAccessToken({
    userId: user.id,
    email: user.email,
    rol_id: user.rol_id,
    rol: rolNombre,
  });

  const refreshToken = generateRefreshToken({ userId: user.id });
  await saveRefreshToken(user.id, refreshToken);
  await updateLastLogin(user.id);

  await logLoginAttempt({
    email: validatedEmail,
    success: true,
    userId: user.id,
    ipAddress,
    userAgent,
  });

  // Obtener perfil completo desde perfil_usuario
  const supabase = getSupabase();
  const { data: profile } = await supabase
    .from('perfil_usuario')
    .select('*')
    .eq('user_id', user.id)
    .maybeSingle();

  // Retornar user con campos compatibles (snake_case para formatUser())
  const userResponse = {
    id: user.id,
    email: user.email,
    nombre: profile?.nombre || '',
    rol: rolNombre, // ✅ rol correcto (Root/Administrador Municipalidad/Recolector/Ciudadano)
    roles: { id_rol: user.rol_id, nombre: rolNombre }, // para formatUser()
    rol_id: user.rol_id, // ✅ rol_id explícito para el frontend
    activo: user.activo,
    avatar_url: profile?.avatar_url ?? null,
    id_zona: profile?.id_zona ?? null,
    primer_apellido: profile?.primer_apellido ?? null,
    segundo_apellido: profile?.segundo_apellido ?? null,
    telefono: profile?.telefono ?? null,
    direccion: profile?.direccion ?? null,
    latitud: profile?.latitud ?? null,
    longitud: profile?.longitud ?? null,
    created_at: user.created_at,
    ultimo_login: user.ultimo_login,
  };

  return { user: userResponse, accessToken, refreshToken };
}

export async function refreshAccessToken(refreshToken) {
  if (!refreshToken) {
    throw authError('No se pudo refrescar la sesión. Por favor, inicia sesión nuevamente.', 'REFRESH_FAILED');
  }

  let payload;
  try {
    payload = verifyToken(refreshToken);
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      throw authError('Tu sesión ha expirado. Por favor, inicia sesión nuevamente.', 'TOKEN_EXPIRED');
    }
    throw authError('Token inválido. Por favor, inicia sesión nuevamente.', 'TOKEN_INVALID');
  }

  if (payload.type !== 'refresh') {
    throw authError('Token inválido. Por favor, inicia sesión nuevamente.', 'TOKEN_INVALID');
  }

  const tokenHash = hashToken(refreshToken);
  const supabase = getSupabase();

  const { data: storedToken, error: tokenError } = await supabase
    .from('refresh_tokens')
    .select('*')
    .eq('user_id', payload.sub)
    .eq('token_hash', tokenHash)
    .eq('revoked', false)
    .gt('expires_at', new Date().toISOString())
    .maybeSingle();

  if (tokenError) throw tokenError;

  if (!storedToken) {
    throw authError('No se pudo refrescar la sesión. Por favor, inicia sesión nuevamente.', 'REFRESH_FAILED');
  }

  const user = await getUserById(payload.sub);
  if (!user || !user.activo) {
    throw authError('No se pudo refrescar la sesión. Por favor, inicia sesión nuevamente.', 'REFRESH_FAILED');
  }

  // Extraer rol nombre desde la relación roles (user.roles → [{ id_rol, nombre }])
  let rolNombre = 'Ciudadano';
  if (user.roles) {
    const roleData = Array.isArray(user.roles) ? user.roles[0] : user.roles;
    if (roleData?.nombre) {
      rolNombre = roleData.nombre;
    }
  }

  // Token ahora incluye rol_id (INT) y rol (nombre correcto)
  const accessToken = generateAccessToken({
    userId: user.id,
    email: user.email,
    rol_id: user.rol_id,
    rol: rolNombre,
  });

  return { accessToken, expiresIn: 900 };
}

export async function logout(userId, refreshToken) {
  const supabase = getSupabase();

  if (refreshToken) {
    const tokenHash = hashToken(refreshToken);
    await supabase
      .from('refresh_tokens')
      .update({ revoked: true })
      .eq('user_id', userId)
      .eq('token_hash', tokenHash);
  } else {
    await supabase
      .from('refresh_tokens')
      .update({ revoked: true })
      .eq('user_id', userId)
      .eq('revoked', false);
  }
}

export async function getCurrentUser(userId) {
  const user = await getUserById(userId);
  if (!user) {
    throw authError('El usuario no fue encontrado.', 'USER_NOT_FOUND');
  }
  return user;
}

function validationError(message, code) {
  const err = new Error(message);
  err.code = code;
  err.statusCode = 400;
  err.isValidation = true;
  return err;
}

export async function updateCurrentUser(userId, datos) {
  const user = await getUserById(userId);

  if (!user) {
    throw authError('El usuario no fue encontrado.', 'USER_NOT_FOUND');
  }

  const supabase = getSupabase();

  const updateData = {};

  // Campos que van a perfil_usuario
  if (datos.nombre !== undefined) {
    updateData.nombre = validation.validateName(datos.nombre);
  }

  if (datos.telefono !== undefined) {
    updateData.telefono = datos.telefono;
  }

  if (datos.direccion !== undefined) {
    updateData.direccion = datos.direccion;
  }

  if (datos.primer_apellido !== undefined) {
    updateData.primer_apellido = String(datos.primer_apellido).trim();
  }

  if (datos.segundo_apellido !== undefined) {
    updateData.segundo_apellido = String(datos.segundo_apellido).trim();
  }

  if (datos.latitud !== undefined) {
    updateData.latitud = datos.latitud;
  }

  if (datos.longitud !== undefined) {
    updateData.longitud = datos.longitud;
  }

  // Si hay datos para actualizar en perfil_usuario
  if (Object.keys(updateData).length > 0) {
    const { data: profileData, error: profileError } = await supabase
      .from('perfil_usuario')
      .select('id_usuario')
      .eq('user_id', userId)
      .maybeSingle();

    if (profileError) throw profileError;

    if (profileData) {
      // Actualizar perfil_usuario existente
      const { error } = await supabase
        .from('perfil_usuario')
        .update(updateData)
        .eq('user_id', userId);

      if (error) throw error;
    } else {
      // Crear perfil_usuario si no existe
      const { error } = await supabase
        .from('perfil_usuario')
        .insert({
          user_id: userId,
          ...updateData,
        });

      if (error) throw error;
    }
  }

  // Si hay cambios en tabla users (actualmente solo podría ser rol_id, pero no lo permitimos aquí)
  const userUpdateData = {};
  userUpdateData.updated_at = new Date().toISOString();

  const { data, error } = await supabase
    .from('users')
    .update(userUpdateData)
    .eq('id', userId)
    .select()
    .single();

  if (error) throw error;

  // Retornar perfil actualizado
  const { data: profile } = await supabase
    .from('perfil_usuario')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();

  return {
    ...data,
    ...profile,
    rol: user.rol,
  };
}

export async function changeCurrentUserPassword(
  userId,
  passwordActual,
  passwordNueva
) {
  const user = await getUserById(userId);

  if (!user) {
    throw authError('El usuario no fue encontrado.', 'USER_NOT_FOUND');
  }

  const passwordValida = await verifyPassword(
    passwordActual,
    user.password_hash
  );

  if (!passwordValida) {
    throw authError(
      'La contraseña actual es incorrecta.',
      'INVALID_PASSWORD'
    );
  }

  validation.validatePassword(passwordNueva);

  const nuevoHash = await hashPassword(passwordNueva);

  const supabase = getSupabase();

  const { error } = await supabase
    .from('users')
    .update({
      password_hash: nuevoHash,
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId);

  if (error) throw error;
}

export async function updateAvatar(userId, file) {
  return updateAvatarInStorage(userId, file);
}

/**
 * Elimina completamente la cuenta del usuario autenticado:
 * - perfil_usuario (CASCADE o manual)
 * - refresh_tokens (CASCADE)
 * - users
 * También se eliminan registros en tablas relacionadas (reportes, etc.)
 * gracias a las FK con ON DELETE SET NULL/CASCADE.
 */
export async function deleteAccount(userId) {
  const supabase = getSupabase();

  // Obtener información del usuario antes de eliminar
  const user = await getUserById(userId);
  if (!user) {
    throw authError('El usuario no fue encontrado.', 'USER_NOT_FOUND');
  }

  // 1. Eliminar profile en perfil_usuario (FK user_id → ON DELETE SET NULL,
  //    pero eliminamos explícitamente para limpiar datos)
  await supabase.from('perfil_usuario').delete().eq('user_id', userId);

  // 2. Revocar todos los refresh tokens
  await supabase
    .from('refresh_tokens')
    .update({ revoked: true })
    .eq('user_id', userId);

  // 3. Eliminar el usuario (FK en refresh_tokens tiene CASCADE)
  const { error } = await supabase.from('users').delete().eq('id', userId);
  if (error) throw error;

  return { deleted: true };
}

/**
 * Exporta los datos personales del usuario.
 * Retorna un objeto con la información del perfil, cuenta y metadatos.
 */
export async function exportUserData(userId) {
  const supabase = getSupabase();

  // Perfil de autenticación
  const { data: userData, error: userError } = await supabase
    .from('users')
    .select('id, email, rol_id, activo, created_at, ultimo_login, roles!inner(id_rol, nombre)')
    .eq('id', userId)
    .single();

  if (userError) throw userError;

  // Perfil extendido
  const { data: profile, error: profileError } = await supabase
    .from('perfil_usuario')
    .select('*')
    .eq('user_id', userId)
    .maybeSingle();

  if (profileError) throw profileError;

  // Notificaciones
  const { data: notificaciones, error: notifError } = await supabase
    .from('notificaciones')
    .select('id_notificacion, titulo, tipo, leida, created_at')
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .limit(50);

  if (notifError) throw notifError;

  // Dispositivos registrados
  const { data: dispositivos, error: dispError } = await supabase
    .from('dispositivos')
    .select('plataforma, modelo, version_app, activo, ultima_conexion, created_at')
    .eq('user_id', userId);

  if (dispError) throw dispError;

  // Reportes del usuario (tabla reportes basada en schemata.txt)
  const { data: reportes, error: repError } = await supabase
    .from('reportes')
    .select('id_reporte, titulo, descripcion, latitud, longitud, created_at')
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .limit(50);

  if (repError) throw repError;

  return {
    exportadoEn: new Date().toISOString(),
    cuenta: {
      email: userData.email,
      rol: userData.roles?.nombre ?? 'Ciudadano',
      activo: userData.activo,
      creada: userData.created_at,
      ultimoLogin: userData.ultimo_login,
    },
    perfil: profile
      ? {
          nombre: profile.nombre,
          telefono: profile.telefono,
          direccion: profile.direccion,
          latitud: profile.latitud,
          longitud: profile.longitud,
        }
      : null,
    notificaciones: notificaciones ?? [],
    dispositivos: dispositivos ?? [],
    reportes: reportes ?? [],
  };
}
