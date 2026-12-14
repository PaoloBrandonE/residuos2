import '../models/reporte_model.dart';
import '../models/zona_model.dart';
import 'api_client.dart';

class ReporteService {
  // ──────────────────────────────────────────────────────────────
  // OBTENER ZONAS desde el backend real
  // ──────────────────────────────────────────────────────────────
  Future<(List<ZonaModel>?, String?)> obtenerZonas() async {
    try {
      final response = await ApiClient.get('/api/zonas');
      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final list = (data['data'] ?? data['zonas'] ?? []) as List<dynamic>;
        final zonas = list
            .map((z) => ZonaModel.fromJson(z as Map<String, dynamic>))
            .toList();
        return (zonas, null);
      }
      return (null, response.error ?? 'Error al cargar las zonas');
    } catch (e) {
      return (null, 'Error al cargar las zonas: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────
  // CREAR REPORTE — conecta con el backend real
  // ──────────────────────────────────────────────────────────────
  Future<(ReporteModel?, String?)> crearReporte({
    required String titulo,
    required String descripcion,
    required double latitud,
    required double longitud,
    required int idZona,
    String? fotoUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'titulo': titulo,
        'descripcion': descripcion,
        'latitud': latitud,
        'longitud': longitud,
        'idZona': idZona,
      };
      if (fotoUrl != null) {
        body['fotoUrl'] = fotoUrl;
      }

      final response = await ApiClient.post(
        '/api/reportes',
        body: body,
        requireAuth: true,
      );

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final reporte = ReporteModel.fromJson(data);
        return (reporte, null);
      }
      return (null, response.error ?? 'Error al crear el reporte');
    } catch (e) {
      return (null, 'Error al crear el reporte: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────
  // LISTAR REPORTES (admin, con filtro opcional)
  // ──────────────────────────────────────────────────────────────
  Future<(List<ReporteModel>?, String?)> listarReportes({
    String? estado,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (estado != null && estado != 'Todos') {
        queryParams['estado'] = estado;
      }

      final response = await ApiClient.get(
        '/api/reportes',
        requireAuth: true,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final list = (data['data'] ?? data['reportes'] ?? []) as List<dynamic>;
        final reportes = list
            .map((r) => ReporteModel.fromJson(r as Map<String, dynamic>))
            .toList();
        return (reportes, null);
      }
      return (null, response.error ?? 'Error al cargar los reportes');
    } catch (e) {
      return (null, 'Error al cargar los reportes: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────
  // LISTAR MIS REPORTES (ciudadano autenticado) — backend real
  // ──────────────────────────────────────────────────────────────
  Future<(List<ReporteModel>?, String?)> listarMisReportes() async {
    try {
      final response = await ApiClient.get(
        '/api/mis-reportes',
        requireAuth: true,
      );

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final list = (data['data'] ?? data['reportes'] ?? []) as List<dynamic>;
        final reportes = list
            .map((r) => ReporteModel.fromJson(r as Map<String, dynamic>))
            .toList();
        return (reportes, null);
      }
      return (null, response.error ?? 'Error al cargar mis reportes');
    } catch (e) {
      return (null, 'Error al cargar mis reportes: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────
  // LISTAR REPORTES POR ZONA (usado en home_screen.dart)
  // ──────────────────────────────────────────────────────────────
  Future<(List<ReporteModel>?, String?)> listarReportesPorZona(
    int idZona, {
    int limite = 5,
  }) async {
    try {
      final response = await ApiClient.get(
        '/api/reportes/zona/$idZona',
        requireAuth: true,
      );

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final list = (data['data'] ?? data['reportes'] ?? []) as List<dynamic>;
        final reportes = list
            .map((r) => ReporteModel.fromJson(r as Map<String, dynamic>))
            .take(limite)
            .toList();
        return (reportes, null);
      }
      return (null, response.error ?? 'Error al cargar los reportes de la zona');
    } catch (e) {
      return (null, 'Error al cargar los reportes de la zona: $e');
    }
  }

  /// Feed de actividad: últimos reportes reales ordenados por created_at DESC.
  Future<(List<ReporteModel>?, String?)> listarActividadReciente({
    int limite = 5,
  }) async {
    try {
      final response = await ApiClient.get(
        '/api/reportes/recientes',
        requireAuth: true,
        queryParameters: {'limit': limite.toString()},
      );

      if (response.success && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final list = (data['reportes'] ?? data['data'] ?? []) as List<dynamic>;
        return (
          list
              .map((reporte) => ReporteModel.fromJson(
                    reporte as Map<String, dynamic>,
                  ))
              .toList(),
          null,
        );
      }
      return (null, response.error ?? 'Error al cargar la actividad reciente');
    } catch (e) {
      return (null, 'Error al cargar la actividad reciente: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────
  // ACTUALIZAR ESTADO DE REPORTE
  // ──────────────────────────────────────────────────────────────
  Future<(bool?, String?)> actualizarEstado(int idReporte, String nuevoEstado) async {
    try {
      final response = await ApiClient.patch(
        '/api/reportes/$idReporte/estado',
        body: {'estado': nuevoEstado},
        requireAuth: true,
      );

      if (response.success) {
        return (true, null);
      }
      return (null, response.error ?? 'Error al actualizar el estado');
    } catch (e) {
      return (null, 'Error al actualizar el estado: $e');
    }
  }
}
