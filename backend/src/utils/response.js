export function success(res, data, statusCode = 200) {
  return res.status(statusCode).json({ success: true, data });
}

export function successMessage(res, message, statusCode = 200) {
  return res.status(statusCode).json({ success: true, message });
}

export function error(res, code, message, statusCode = 400) {
  return res.status(statusCode).json({
    success: false,
    error: { code, message },
  });
}

export function formatUser(row) {
  if (!row) return null;

  // Extraer nombre del rol desde roles anidado (nuevo schema)
  let rolNombre = 'Ciudadano'; // default
  if (row.roles) {
    const roleData = Array.isArray(row.roles) ? row.roles[0] : row.roles;
    if (roleData?.nombre) {
      rolNombre = roleData.nombre;
    }
  }

  return {
    id: row.id,
    email: row.email,
    nombre: row.nombre,
    rol: rolNombre,
    rolId: row.rol_id ?? row.roles?.id_rol ?? null,
    activo: row.activo,
    avatarUrl: row.avatar_url ?? null,
    idZona: row.id_zona ?? null,
    primerApellido: row.primer_apellido ?? null,
    segundoApellido: row.segundo_apellido ?? null,
    telefono: row.telefono ?? null,
    direccion: row.direccion ?? null,
    latitud: row.latitud != null ? Number(row.latitud) : null,
    longitud: row.longitud != null ? Number(row.longitud) : null,
    createdAt: row.created_at,
    ultimoLogin: row.ultimo_login ?? null,
  };
}

export function formatUnidad(row) {
  if (!row) return null;

  return {
    idUnidad: row.id_unidad,
    codigo: row.codigo,
    nombre: row.nombre,
    placa: row.placa ?? null,
    capacidadKg: row.capacidad_kg ?? null,
    colorHex: row.color_hex ?? null,
    estado: row.estado,
    ruta: row.ruta
      ? { idRuta: row.ruta.id_ruta, nombre: row.ruta.nombre }
      : null,
    ultimaUbicacion: row.ultima_ubicacion
      ? {
          latitud: Number(row.ultima_ubicacion.latitud),
          longitud: Number(row.ultima_ubicacion.longitud),
          velocidadKmh: row.ultima_ubicacion.velocidad_kmh ?? null,
          rumbo: row.ultima_ubicacion.rumbo ?? null,
          registradoEn: row.ultima_ubicacion.registrado_en,
        }
      : null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function formatUbicacion(row) {
  if (!row) return null;

  return {
    idUbicacion: row.id_ubicacion,
    idUnidad: row.id_unidad,
    latitud: Number(row.latitud),
    longitud: Number(row.longitud),
    velocidadKmh: row.velocidad_kmh ?? null,
    rumbo: row.rumbo ?? null,
    fuente: row.fuente,
    registradoEn: row.registrado_en,
  };
}

export function formatRecoleccion(row) {
  if (!row) return null;

  return {
    idRecoleccion: row.id_recoleccion,
    idUnidad: row.id_unidad ?? null,
    idRuta: row.id_ruta ?? null,
    tipoResiduo: row.tipo_residuo,
    pesoKg: Number(row.peso_kg),
    registradoPor: row.registrado_por ?? null,
    fecha: row.fecha,
  };
}

export function formatLegacyUsuario(row) {
  if (!row) return null;

  // Procesar rol desde users.roles (nueva estructura)
  let rolFormato = null;
  if (row.users) {
    const roleData = Array.isArray(row.users.roles)
      ? row.users.roles[0]
      : row.users.roles;
    if (roleData) {
      rolFormato = { idRol: roleData.id_rol, nombre: roleData.nombre };
    }
  }

  // Combinar apellidos o usar vacío si no existen
  const apellido = row.primer_apellido && row.segundo_apellido
    ? `${row.primer_apellido} ${row.segundo_apellido}`
    : row.primer_apellido || row.segundo_apellido || '';

  // Procesar zona
  let zonaFormato = null;
  if (row.zonas) {
    zonaFormato = { idZona: row.zonas.id_zona, nombre: row.zonas.nombre };
  } else if (row.id_zona) {
    // Fallback si solo tenemos id_zona
    zonaFormato = { idZona: row.id_zona, nombre: null };
  }

  return {
    idUsuario: row.id_usuario,
    nombre: row.nombre,
    apellido: apellido,
    correo: row.users?.email || null, // Email desde tabla users
    telefono: row.telefono ?? '',
    direccion: row.direccion ?? null,
    latitud: row.latitud ?? null,
    longitud: row.longitud ?? null,
    estado: row.estado,
    fechaRegistro: row.fecha_registro,
    rol: rolFormato,
    zona: zonaFormato,
  };
}
