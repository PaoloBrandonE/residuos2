import 'api_client.dart';
import 'reporte_service.dart';
import '../models/reporte_model.dart'; // ✅ IMPORTACIÓN CORRECTA

class EstadisticasUsuariosModel {
  final int totalUsuarios, usuariosActivos, usuariosInactivos;
  final List<Map<String, dynamic>> usuariosPorRol;
  EstadisticasUsuariosModel({
    required this.totalUsuarios,
    required this.usuariosActivos,
    required this.usuariosInactivos,
    required this.usuariosPorRol,
  });
  factory EstadisticasUsuariosModel.fromJson(Map<String, dynamic> json) {
    final d = Map<String, dynamic>.from(json['usuarios'] as Map? ?? json);
    return EstadisticasUsuariosModel(
      totalUsuarios: (d['total'] as num?)?.toInt() ??
          (d['totalUsuarios'] as num?)?.toInt() ??
          0,
      usuariosActivos: (d['activos'] as num?)?.toInt() ??
          (d['usuariosActivos'] as num?)?.toInt() ??
          0,
      usuariosInactivos: (d['inactivos'] as num?)?.toInt() ??
          (d['usuariosInactivos'] as num?)?.toInt() ??
          0,
      usuariosPorRol:
          ((d['porRol'] ?? d['usuariosPorRol']) as List?)
              ?.map((x) => Map<String, dynamic>.from(x as Map))
              .toList() ??
          [],
    );
  }
}

class EstadisticasRutasModel {
  final int totalRutas;
  final int rutasActivas;
  final int rutasInactivas;
  final int recoleccionesHoy;
  final int recoleccionesMes;

  EstadisticasRutasModel({
    required this.totalRutas,
    required this.rutasActivas,
    required this.rutasInactivas,
    this.recoleccionesHoy = 0,
    this.recoleccionesMes = 0,
  });

  factory EstadisticasRutasModel.fromJson(Map<String, dynamic> d) =>
      EstadisticasRutasModel(
        totalRutas: (d['total'] as num?)?.toInt() ??
            (d['totalRutas'] as num?)?.toInt() ??
            0,
        rutasActivas: (d['activas'] as num?)?.toInt() ??
            (d['rutasActivas'] as num?)?.toInt() ??
            0,
        rutasInactivas: (d['inactivas'] as num?)?.toInt() ??
            (d['rutasInactivas'] as num?)?.toInt() ??
            0,
        recoleccionesHoy: (d['recoleccionesHoy'] as num?)?.toInt() ?? 0,
        recoleccionesMes: (d['recoleccionesMes'] as num?)?.toInt() ?? 0,
      );
}

class EstadisticasResiduosModel {
  final Map<String, int> residuosPorTipo;
  final double totalKg;
  final double promedioDiario;
  final DateTime? desde;
  final DateTime? hasta;
  EstadisticasResiduosModel({
    required this.residuosPorTipo,
    required this.totalKg,
    required this.promedioDiario,
    this.desde,
    this.hasta,
  });
  factory EstadisticasResiduosModel.fromJson(Map<String, dynamic> json) {
    final residuosPorTipo = <String, int>{};
    final porTipoList = (json['porTipo'] ?? json['residuos_por_tipo']) as List?;
    if (porTipoList != null) {
      for (final entry in porTipoList) {
        if (entry is Map) {
          residuosPorTipo[entry['tipo']?.toString() ?? ''] =
              (entry['kg'] as num?)?.toInt() ?? 0;
        }
      }
    }
    return EstadisticasResiduosModel(
      residuosPorTipo: residuosPorTipo,
      totalKg: ((json['totalKg'] ?? json['total_kg']) as num?)?.toDouble() ?? 0,
      promedioDiario:
          ((json['promedioDiario'] ?? json['promedio_diario']) as num?)
                  ?.toDouble() ??
              0,
      desde:
          json['desde'] != null ? DateTime.tryParse(json['desde'].toString()) : null,
      hasta:
          json['hasta'] != null ? DateTime.tryParse(json['hasta'].toString()) : null,
    );
  }
}

class EstadisticasService {
  final _reportes = ReporteService();

  Future<(EstadisticasUsuariosModel?, String?)> obtenerEstadisticasUsuarios() async {
    try {
      final r = await ApiClient.get('/api/estadisticas/usuarios', requireAuth: true);
      return r.success
          ? (EstadisticasUsuariosModel.fromJson(Map<String, dynamic>.from(r.data as Map)), null)
          : (null, r.error);
    } catch (e) {
      return (null, '$e');
    }
  }

  Future<(EstadisticasRutasModel?, String?)> obtenerEstadisticasRutas() async {
    try {
      final r = await ApiClient.get('/api/estadisticas/rutas', requireAuth: true);
      return r.success
          ? (EstadisticasRutasModel.fromJson(Map<String, dynamic>.from(r.data as Map)), null)
          : (null, r.error);
    } catch (e) {
      return (null, '$e');
    }
  }

  Future<(EstadisticasResiduosModel?, String?)> obtenerEstadisticasResiduos({
    DateTime? desde,
    DateTime? hasta,
  }) async {
    try {
      var path = '/api/estadisticas/residuos';
      final params = <String>[];
      if (desde != null) {
        params.add('desde=${desde.toIso8601String().split('T').first}');
      }
      if (hasta != null) {
        params.add('hasta=${hasta.toIso8601String().split('T').first}');
      }
      if (params.isNotEmpty) {
        path += '?${params.join('&')}';
      }
      final r = await ApiClient.get(path, requireAuth: true);
      return r.success
          ? (EstadisticasResiduosModel.fromJson(Map<String, dynamic>.from(r.data as Map)), null)
          : (null, r.error);
    } catch (e) {
      return (null, 'Error al obtener estadísticas de residuos: $e');
    }
  }

  Future<Map<String, dynamic>> obtenerResumen({required String emailUsuario}) async {
    try {
      // Realizar las tres llamadas en paralelo + mis reportes
      final results = await Future.wait([
        obtenerEstadisticasUsuarios(),
        obtenerEstadisticasRutas(),
        obtenerEstadisticasResiduos(
          desde: DateTime(DateTime.now().year, DateTime.now().month, 1),
          hasta: DateTime.now(),
        ),
        _reportes.listarMisReportes(),
      ]);

      final usuarios = results[0] as (EstadisticasUsuariosModel?, String?);
      final rutas = results[1] as (EstadisticasRutasModel?, String?);
      final residuos = results[2] as (EstadisticasResiduosModel?, String?);
      final misReportesRes = results[3] as (List<ReporteModel>?, String?);

      int rol(String nombre) =>
          usuarios.$1?.usuariosPorRol
              .where((item) => item['nombre'] == nombre)
              .fold<int>(0, (suma, item) =>
                  suma + ((item['total'] as num?)?.toInt() ?? 0)) ??
          0;

      final misReportes = misReportesRes.$1 ?? [];

      return {
        'totalUsuarios': usuarios.$1?.totalUsuarios ?? 0,
        'totalCiudadanos': rol('Ciudadano'),
        'totalRecolectores': rol('Recolector'),
        'rutasActivas': rutas.$1?.rutasActivas ?? 0,
        'reportesPendientes':
            misReportes.where((r) => r.estado == 'Pendiente').length,
        'alertasHoy': 0,
        'residuosMesTon': (residuos.$1?.totalKg ?? 0) / 1000,
        'misReportes': misReportes.length,
        'ultimoReporteEstado':
            misReportes.isEmpty ? null : misReportes.first.estado,
        'reciclajeHoyKg': 0,
      };
    } catch (_) {
      return {
        'totalUsuarios': 0,
        'totalCiudadanos': 0,
        'totalRecolectores': 0,
        'rutasActivas': 0,
        'reportesPendientes': 0,
        'alertasHoy': 0,
        'residuosMesTon': 0.0,
        'misReportes': 0,
        'ultimoReporteEstado': null,
        'reciclajeHoyKg': 0,
      };
    }
  }
}