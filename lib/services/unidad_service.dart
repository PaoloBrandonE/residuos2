import 'api_client.dart';

/// Modelo para Unidad (Camión de recolección) — formato real del backend
class UnidadModel {
  final int idUnidad;
  final String codigo;
  final String nombre;
  final String? placa;
  final double? capacidadKg;
  final String? colorHex;
  final bool estado;
  final Map<String, dynamic>? ruta;
  final Map<String, dynamic>? ultimaUbicacion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UnidadModel({
    required this.idUnidad,
    required this.codigo,
    required this.nombre,
    this.placa,
    this.capacidadKg,
    this.colorHex,
    required this.estado,
    this.ruta,
    this.ultimaUbicacion,
    this.createdAt,
    this.updatedAt,
  });

  String get nombreDisplay => nombre.isNotEmpty ? nombre : codigo;
  bool get tieneUbicacion => ultimaUbicacion != null;

  factory UnidadModel.fromJson(Map<String, dynamic> json) {
    return UnidadModel(
      idUnidad: (json['idUnidad'] ?? json['id_unidad'] ?? 0) as int,
      codigo: json['codigo'] ?? '',
      nombre: json['nombre'] ?? '',
      placa: json['placa'],
      capacidadKg: (json['capacidadKg'] ?? json['capacidad_kg'])?.toDouble(),
      colorHex: json['colorHex'] ?? json['color_hex'],
      estado: json['estado'] ?? true,
      ruta: json['ruta'] as Map<String, dynamic>?,
      ultimaUbicacion: json['ultimaUbicacion'] as Map<String, dynamic>?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }
}

/// Modelo para Ubicación GPS — formato real del backend
class UbicacionModel {
  final int idUbicacion;
  final int idUnidad;
  final double latitud;
  final double longitud;
  final double? velocidadKmh;
  final double? rumbo;
  final String? fuente;
  final DateTime registradoEn;

  UbicacionModel({
    required this.idUbicacion,
    required this.idUnidad,
    required this.latitud,
    required this.longitud,
    this.velocidadKmh,
    this.rumbo,
    this.fuente,
    required this.registradoEn,
  });

  factory UbicacionModel.fromJson(Map<String, dynamic> json) {
    return UbicacionModel(
      idUbicacion: (json['idUbicacion'] ?? json['id_ubicacion'] ?? 0) as int,
      idUnidad: (json['idUnidad'] ?? json['id_unidad'] ?? 0) as int,
      latitud: (json['latitud'] as num?)?.toDouble() ?? 0.0,
      longitud: (json['longitud'] as num?)?.toDouble() ?? 0.0,
      velocidadKmh: (json['velocidadKmh'] ?? json['velocidad_kmh'])?.toDouble(),
      rumbo: (json['rumbo'] as num?)?.toDouble(),
      fuente: json['fuente'],
      registradoEn: (json['registradoEn'] ?? json['registrado_en']) != null
          ? DateTime.parse((json['registradoEn'] ?? json['registrado_en']) as String)
          : DateTime.now(),
    );
  }
}

/// Servicio para gestión de unidades (camiones) y monitoreo de ubicaciones
class UnidadService {
  /// Lista todas las unidades disponibles
  Future<(List<UnidadModel>?, String?)> listarUnidades() async {
    try {
      final response = await ApiClient.get(
        '/api/unidades',
        requireAuth: true,
      );

      if (response.success) {
        final data = response.data;
        List<UnidadModel> unidades = [];

        if (data is Map) {
          final list = data['unidades'] as List? ?? [];
          unidades =
              list.map((u) => UnidadModel.fromJson(u as Map<String, dynamic>))
                  .toList();
        } else if (data is List) {
          unidades =
              data.map((u) => UnidadModel.fromJson(u as Map<String, dynamic>))
                  .toList();
        }

        return (unidades, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al listar unidades: $e');
    }
  }

  /// Obtiene detalles de una unidad específica
  Future<(UnidadModel?, String?)> obtenerUnidad(String id) async {
    try {
      final response = await ApiClient.get(
        '/api/unidades/$id',
        requireAuth: true,
      );

      if (response.success) {
        final unidad = UnidadModel.fromJson(response.data as Map<String, dynamic>);
        return (unidad, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al obtener unidad: $e');
    }
  }

  /// Obtiene la última ubicación registrada de una unidad
  Future<(UbicacionModel?, String?)> obtenerUltimaUbicacion(int unidadId) async {
    try {
      final response = await ApiClient.get(
        '/api/unidades/$unidadId/ubicacion',
        requireAuth: true,
      );

      if (response.success) {
        final ubicacion =
            UbicacionModel.fromJson(response.data as Map<String, dynamic>);
        return (ubicacion, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al obtener última ubicación: $e');
    }
  }

  /// Obtiene el historial de ubicaciones de una unidad con filtros opcionales
  Future<(List<UbicacionModel>?, String?)> obtenerHistorialUbicaciones(
    int unidadId, {
    DateTime? desde,
    DateTime? hasta,
    int? limit,
  }) async {
    try {
      var path = '/api/unidades/$unidadId/historial';
      final params = <String>[];

      if (desde != null) {
        params.add('desde=${desde.toIso8601String()}');
      }
      if (hasta != null) {
        params.add('hasta=${hasta.toIso8601String()}');
      }
      if (limit != null) {
        params.add('limit=$limit');
      }

      if (params.isNotEmpty) {
        path += '?${params.join('&')}';
      }

      final response = await ApiClient.get(
        path,
        requireAuth: true,
      );

      if (response.success) {
        final data = response.data;
        List<UbicacionModel> ubicaciones = [];

        if (data is Map) {
          final list = data['historial'] as List? ?? [];
          ubicaciones = list
              .map((u) => UbicacionModel.fromJson(u as Map<String, dynamic>))
              .toList();
        } else if (data is List) {
          ubicaciones = data
              .map((u) => UbicacionModel.fromJson(u as Map<String, dynamic>))
              .toList();
        }

        return (ubicaciones, null);
      } else {
        return (null, response.error);
      }
    } catch (e) {
      return (null, 'Error al obtener historial de ubicaciones: $e');
    }
  }
}