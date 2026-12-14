/**
 * Modelos de Monitoreo y Analítica — espejo de los modelos Flutter:
 *   - EstadisticasUsuariosModel / EstadisticasRutasModel / EstadisticasResiduosModel
 *   - RecolectorMonitoreoModel (monitoreo_screen.dart)
 *   - UnidadModel / UbicacionModel (unidad_service.dart)
 *
 * Endpoints consumidos (backend real):
 *   - GET /api/estadisticas/usuarios
 *   - GET /api/estadisticas/rutas
 *   - GET /api/estadisticas/residuos?desde=&hasta=
 *   - GET /api/estadisticas/alertas
 *   - GET /api/recolectores
 *   - GET /api/unidades
 *   - GET /api/unidades/:id/ubicacion
 *   - GET /api/unidades/:id/historial
 */

// ── Estadísticas de usuarios ───────────────────────────────
export interface EstadisticasUsuariosModel {
  totalUsuarios: number;
  usuariosActivos: number;
  usuariosInactivos: number;
  usuariosPorRol: Array<{ nombre: string; total: number }>;
  usuariosPorZona: Array<{ nombre: string; total: number }>;
  registrosPorMes: Array<{ mes: string; total: number }>;
}

// ── Estadísticas de rutas ──────────────────────────────────
export interface EstadisticasRutasModel {
  totalRutas: number;
  rutasActivas: number;
  rutasInactivas: number;
  promedioPuntosPorRuta: number;
  rutasPorZona: Array<{ nombre: string; total: number }>;
  detalle: Array<{
    idRuta: number;
    nombre: string;
    estado: boolean;
    zona: string;
    numPuntos: number;
  }>;
}

// ── Estadísticas de residuos ───────────────────────────────
export interface EstadisticasResiduosModel {
  totalKg: number;
  totalRecolecciones: number;
  residuosPorTipo: Array<{ tipo: string; total: number }>;
  residuosPorMes: Array<{ mes: string; kg: number; total: number }>;
  reportesCiudadanos: {
    total: number;
    porEstado: Array<{ nombre: string; total: number }>;
  };
}

// ── Estadísticas de alertas ────────────────────────────────
export interface EstadisticasAlertasModel {
  total: number;
  sinLeer: number;
  hoy: number;
  porTipo: Array<{ nombre: string; total: number }>;
  porMes: Array<{ mes: string; total: number }>;
}

// ── Resumen del dashboard municipal ────────────────────────
export interface ResumenMunicipal {
  totalUsuarios: number;
  totalRecolectores: number;
  rutasActivas: number;
  reportesPendientes: number;
  alertasHoy: number;
  residuosMesTon: number;
  totalRecolectoresMonitoreo: number;
  recolectoresEnLinea: number;
}

// ── Monitoreo de recolectores ──────────────────────────────
export interface RecolectorMonitoreoModel {
  id: string;
  nombre: string;
  email: string;
  activo: boolean;
  avatarUrl: string | null;
  latitud: number | null;
  longitud: number | null;
  actualizadaEn: string | null;
}

export function hasUbicacion(r: RecolectorMonitoreoModel): boolean {
  return r.latitud != null && r.longitud != null;
}

// ── Seguimiento de unidades ────────────────────────────────
export interface UnidadSeguimientoModel {
  idUnidad: number;
  codigo: string;
  nombre: string;
  placa: string | null;
  capacidadKg: number | null;
  colorHex: string | null;
  estado: boolean;
  ruta: { nombre?: string; idRuta?: number } | null;
  ultimaUbicacion: {
    latitud?: number;
    longitud?: number;
    velocidadKmh?: number | null;
    registradoEn?: string;
  } | null;
}

// ── Ubicación GPS ──────────────────────────────────────────
export interface UbicacionModel {
  idUbicacion: number;
  idUnidad: number;
  latitud: number;
  longitud: number;
  velocidadKmh: number | null;
  rumbo: number | null;
  fuente: string | null;
  registradoEn: string;
}

// ── Helpers de parseo (espejo de fromJson en Flutter) ──────
export function fromEstadisticasUsuarios(json: Record<string, any>): EstadisticasUsuariosModel {
  const d = json['usuarios'] ?? json;
  return {
    totalUsuarios: (d?.['total'] as number) ?? (d?.['totalUsuarios'] as number) ?? 0,
    usuariosActivos: (d?.['activos'] as number) ?? (d?.['usuariosActivos'] as number) ?? 0,
    usuariosInactivos: (d?.['inactivos'] as number) ?? (d?.['usuariosInactivos'] as number) ?? 0,
    usuariosPorRol: ((d?.['porRol'] ?? d?.['usuariosPorRol']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ nombre: String(x['nombre'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
    usuariosPorZona: ((d?.['porZona'] ?? d?.['usuariosPorZona']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ nombre: String(x['nombre'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
    registrosPorMes: ((d?.['registrosPorMes'] ?? d?.['registros_por_mes']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ mes: String(x['mes'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
  };
}

export function fromEstadisticasRutas(json: Record<string, any>): EstadisticasRutasModel {
  return {
    totalRutas: (json['total'] as number) ?? (json['totalRutas'] as number) ?? 0,
    rutasActivas: (json['activas'] as number) ?? (json['rutasActivas'] as number) ?? 0,
    rutasInactivas: (json['inactivas'] as number) ?? (json['rutasInactivas'] as number) ?? 0,
    promedioPuntosPorRuta: (json['promedioPuntosPorRuta'] as number) ?? 0,
    rutasPorZona: ((json['porZona'] ?? json['rutasPorZona']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ nombre: String(x['nombre'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
    detalle: ((json['detalle'] ?? json['detalleRutas']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({
        idRuta: (x['idRuta'] ?? x['id_ruta'] ?? 0) as number,
        nombre: String(x['nombre'] ?? ''),
        estado: x['estado'] ?? true,
        zona: String(x['zona'] ?? ''),
        numPuntos: (x['numPuntos'] ?? x['num_puntos'] ?? 0) as number,
      })) ?? [],
  };
}

export function fromEstadisticasResiduos(json: Record<string, any>): EstadisticasResiduosModel {
  const reportes = json['reportesCiudadanos'] ?? {};
  return {
    totalKg: (json['totalKg'] ?? json['total_kg'] ?? 0) as number,
    totalRecolecciones: (json['totalRecolecciones'] ?? json['total_recolecciones'] ?? 0) as number,
    residuosPorTipo: ((json['porTipo'] ?? json['residuos_por_tipo']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ tipo: String(x['tipo'] ?? ''), total: (x['total'] as number) ?? (x['kg'] as number) ?? 0 })) ?? [],
    residuosPorMes: ((json['porMes'] ?? json['residuos_por_mes']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ mes: String(x['mes'] ?? ''), kg: (x['kg'] as number) ?? 0, total: (x['total'] as number) ?? 0 })) ?? [],
    reportesCiudadanos: {
      total: (reportes['total'] as number) ?? 0,
      porEstado: ((reportes['porEstado'] ?? reportes['por_estado']) as Array<Record<string, any>> | undefined)
        ?.map((x) => ({ nombre: String(x['nombre'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
    },
  };
}

export function fromEstadisticasAlertas(json: Record<string, any>): EstadisticasAlertasModel {
  return {
    total: (json['total'] as number) ?? 0,
    sinLeer: (json['sinLeer'] ?? json['sin_leer'] ?? 0) as number,
    hoy: (json['hoy'] as number) ?? 0,
    porTipo: ((json['porTipo'] ?? json['por_tipo']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ nombre: String(x['nombre'] ?? x['tipo'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
    porMes: ((json['porMes'] ?? json['por_mes']) as Array<Record<string, any>> | undefined)
      ?.map((x) => ({ mes: String(x['mes'] ?? ''), total: (x['total'] as number) ?? 0 })) ?? [],
  };
}

export function fromRecolector(json: Record<string, any>): RecolectorMonitoreoModel {
  const ubicacion = json['ubicacion'] as Record<string, any> | null;
  return {
    id: json['id']?.toString() ?? '',
    nombre: json['nombre']?.toString() ?? 'Recolector sin nombre',
    email: json['email']?.toString() ?? '',
    activo: json['activo'] !== false,
    avatarUrl: json['avatarUrl']?.toString() ?? null,
    latitud: ubicacion?.['latitud'] != null ? Number(ubicacion['latitud']) : null,
    longitud: ubicacion?.['longitud'] != null ? Number(ubicacion['longitud']) : null,
    actualizadaEn: ubicacion?.['actualizadaEn']?.toString() ?? null,
  };
}

export function fromUnidad(json: Record<string, any>): UnidadSeguimientoModel {
  const ruta = json['ruta'] as Record<string, any> | null;
  const ubicacion = json['ultimaUbicacion'] as Record<string, any> | null;
  return {
    idUnidad: (json['idUnidad'] ?? json['id_unidad'] ?? 0) as number,
    codigo: json['codigo']?.toString() ?? '',
    nombre: json['nombre']?.toString() ?? '',
    placa: json['placa']?.toString() ?? null,
    capacidadKg: json['capacidadKg'] ?? json['capacidad_kg'] ?? null,
    colorHex: json['colorHex'] ?? json['color_hex'] ?? null,
    estado: json['estado'] !== false,
    ruta: ruta ? { nombre: ruta['nombre']?.toString(), idRuta: ruta['idRuta'] ?? ruta['id_ruta'] } : null,
    ultimaUbicacion: ubicacion
      ? {
          latitud: ubicacion['latitud'] != null ? Number(ubicacion['latitud']) : undefined,
          longitud: ubicacion['longitud'] != null ? Number(ubicacion['longitud']) : undefined,
          velocidadKmh: ubicacion['velocidadKmh'] ?? ubicacion['velocidad_kmh'] ?? null,
          registradoEn: ubicacion['registradoEn'] ?? ubicacion['registrado_en'] ?? null,
        }
      : null,
  };
}

export function fromUbicacion(json: Record<string, any>): UbicacionModel {
  return {
    idUbicacion: (json['idUbicacion'] ?? json['id_ubicacion'] ?? 0) as number,
    idUnidad: (json['idUnidad'] ?? json['id_unidad'] ?? 0) as number,
    latitud: Number(json['latitud'] ?? 0),
    longitud: Number(json['longitud'] ?? 0),
    velocidadKmh: json['velocidadKmh'] ?? json['velocidad_kmh'] ?? null,
    rumbo: json['rumbo'] ?? null,
    fuente: json['fuente']?.toString() ?? null,
    registradoEn: (json['registradoEn'] ?? json['registrado_en'])?.toString() ?? new Date().toISOString(),
  };
}