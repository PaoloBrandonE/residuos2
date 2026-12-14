/**
 * Modelos de usuario — espejo de lib/models/user_models.dart (Flutter).
 *
 * Fuente de verdad del backend (formatUser):
 *   id, email, nombre, rol (string), rolId (int), activo,
 *   avatarUrl, idZona, createdAt, ultimoLogin
 *
 * El frontend Flutter además lee campos de perfil_usuario:
 *   primer_apellido, segundo_apellido, telefono, direccion,
 *   latitud, longitud, id_zona, fecha_registro
 */

export interface RolModel {
  idRol: number;
  nombre: string;
}

export interface ZonaModel {
  idZona: number;
  nombre: string;
}

export interface UsuarioModel {
  idUsuario: number;
  nombre: string;
  apellido: string;
  correo: string;
  telefono: string;
  estado: boolean;
  rol: RolModel;
  zona: ZonaModel;
  fechaRegistro: string;
}

export interface PerfilUsuarioModel {
  /** UUID de users.id (auth) */
  id: string;
  /** Nombre desde perfil_usuario */
  nombre: string;
  /** Primer apellido desde perfil_usuario */
  primerApellido?: string | null;
  /** Segundo apellido desde perfil_usuario */
  segundoApellido?: string | null;
  /** Email desde users */
  email: string;
  /** Nombre del rol ('Root', 'Administrador Municipalidad', 'Recolector', 'Ciudadano') */
  rol: string;
  /** ID numérico del rol (users.rol_id → roles.id_rol) */
  rolId?: number | null;
  /** Teléfono desde perfil_usuario */
  telefono?: string | null;
  /** Dirección desde perfil_usuario */
  direccion?: string | null;
  /** Municipio (campo legacy de UI; no existe en la BD actual) */
  municipio?: string | null;
  /** Estado de la cuenta */
  estado: boolean;
  /** URL del avatar */
  avatarUrl?: string | null;
  /** Zona asignada (perfil_usuario.id_zona) */
  idZona?: number | null;
  /** Latitud de la vivienda */
  latitud?: number | null;
  /** Longitud de la vivienda */
  longitud?: number | null;
  /** Fecha de registro */
  fechaRegistro?: string | null;
}

/**
 * Gestor Global de Usuarios (Rol Root) — tabla users.
 *
 * Fuente principal: GET /api/users (formatUser backend)
 *   id, email, rol (string), rolId (int), activo, avatarUrl, createdAt, ultimoLogin
 *
 * Enriquecido con GET /api/usuarios (formatLegacyUsuario backend):
 *   nombre, apellido (primer + segundo) — para nombre completo
 */
export interface RootUserModel {
  /** UUID de users.id */
  id: string;
  /** Email desde users */
  email: string;
  /** Nombre completo (nombre + apellidos) desde perfil_usuario */
  nombreCompleto: string;
  /** Nombre del rol desde roles */
  rol: string;
  /** ID del rol (roles.id_rol) */
  rolId: number | null;
  /** Estado de la cuenta */
  activo: boolean;
  /** URL del avatar */
  avatarUrl: string | null;
  /** Fecha de registro (users.created_at) */
  fechaRegistro: string | null;
  /** Último inicio de sesión */
  ultimoLogin: string | null;
}

/** Rol de la tabla roles — fuente: GET /api/roles */
export interface RootRolModel {
  idRol: number;
  nombre: string;
}

/** Filtros del Gestor Global de Usuarios */
export interface RootUserFilters {
  busqueda: string;
  rol: string;
  estado: 'todos' | 'activos' | 'inactivos';
}

/** Índice de avatar de users por email para cruzar con perfiles */
export type AvatarIndex = Record<string, string | null>;

/** Mapea formatUser (backend /api/users) a RootUserModel */
export function rootUserFromJson(json: Record<string, any>): RootUserModel {
  return {
    id: json['id']?.toString() ?? '',
    email: json['email'] ?? '',
    nombreCompleto: json['nombreCompleto'] ?? '',
    rol: json['rol'] ?? 'Ciudadano',
    rolId: (json['rolId'] ?? json['rol_id'] ?? json['roles']?.id_rol ?? null) as number | null,
    activo: json['activo'] ?? true,
    avatarUrl: json['avatarUrl'] ?? json['avatar_url'] ?? null,
    fechaRegistro: json['createdAt'] ?? json['created_at'] ?? json['fechaRegistro'] ?? null,
    ultimoLogin: json['ultimoLogin'] ?? json['ultimo_login'] ?? null,
  };
}

/** Construye el índice nombreCompleto por email desde /api/usuarios */
export function buildNombreIndex(
  perfiles: Array<Record<string, any>>
): Record<string, string> {
  const index: Record<string, string> = {};
  for (const p of perfiles) {
    const correo = p['correo'] ?? p['email'] ?? '';
    if (!correo) continue;
    const nombre = p['nombre'] ?? '';
    const apellido = p['apellido'] ?? '';
    index[correo] = [nombre, apellido].filter(Boolean).join(' ').trim();
  }
  return index;
}

/** Mapea la respuesta /api/roles a RootRolModel[] */
export function rootRolesFromJson(json: Record<string, any>): RootRolModel[] {
  const raw = (json['roles'] ?? json['data'] ?? []) as Array<Record<string, any>>;
  return raw.map((r) => ({
    idRol: (r['idRol'] ?? r['id_rol'] ?? 0) as number,
    nombre: r['nombre'] ?? '',
  }));
}

/** Getters equivalentes a PerfilUsuarioModel */
export function getNombreCompleto(u: PerfilUsuarioModel): string {
  const partes = [
    u.nombre,
    u.primerApellido?.trim() ?? '',
    u.segundoApellido?.trim() ?? '',
  ].filter(Boolean);
  return partes.join(' ').trim();
}

/** Inicial del nombre para el avatar */
export function getAvatarInicial(u: PerfilUsuarioModel): string {
  return u.nombre.length > 0 ? u.nombre[0].toUpperCase() : 'U';
}

/** Verifica si es Root o Administrador Municipalidad */
export function esAdmin(u: PerfilUsuarioModel): boolean {
  return u.rol === 'Root' || u.rol === 'Administrador Municipalidad';
}

/** Verifica si es Recolector */
export function esRecolector(u: PerfilUsuarioModel): boolean {
  return u.rol === 'Recolector';
}

/** Verifica si es Ciudadano */
export function esCiudadano(u: PerfilUsuarioModel): boolean {
  return u.rol === 'Ciudadano';
}

/** Verifica si tiene coordenadas registradas */
export function tieneUbicacion(u: PerfilUsuarioModel): boolean {
  return u.latitud != null && u.longitud != null;
}

/** Mapea la respuesta del backend (formatUser) al modelo PerfilUsuarioModel */
export function perfilUsuarioFromJson(json: Record<string, any>): PerfilUsuarioModel {
  return {
    id: json['id']?.toString() ?? '',
    nombre: json['nombre'] ?? json['name'] ?? '',
    primerApellido:
      json['primer_apellido'] ?? json['primerApellido'] ?? json['first_surname'] ?? null,
    segundoApellido:
      json['segundo_apellido'] ?? json['segundoApellido'] ?? json['second_surname'] ?? null,
    email: json['email'] ?? '',
    rol: json['rol'] ?? json['role'] ?? 'Usuario',
    rolId: (json['rolId'] ?? json['rol_id'] ?? json['roleId']) as number | null | undefined,
    telefono: json['telefono'] ?? json['phone'] ?? null,
    direccion: json['direccion'] ?? json['address'] ?? null,
    municipio: json['municipio'] ?? json['municipality'] ?? null,
    estado: json['estado'] ?? json['activo'] ?? json['active'] ?? true,
    avatarUrl:
      json['avatarUrl'] ?? json['avatar_url'] ?? json['avatar'] ?? json['fotoUrl'] ?? json['photo_url'] ?? null,
    idZona: (json['idZona'] ?? json['id_zona'] ?? json['zonaId']) as number | null | undefined,
    latitud: asNumber(json['latitud'] ?? json['latitude'] ?? json['lat']),
    longitud: asNumber(json['longitud'] ?? json['longitude'] ?? json['lng']),
    fechaRegistro:
      json['fechaRegistro'] ?? json['fecha_registro'] ?? json['createdAt'] ?? json['created_at'] ?? null,
  };
}

function asNumber(v: unknown): number | null | undefined {
  if (v == null) return undefined;
  const n = Number(v);
  return Number.isNaN(n) ? undefined : n;
}