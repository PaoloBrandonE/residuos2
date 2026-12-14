import 'dart:async';
import 'package:flutter/foundation.dart';
import 'ubicacion_service.dart';
import 'recolector_monitor_service.dart';

// ══════════════════════════════════════════════════════════════════
// SERVICIO — Seguimiento en Vivo del Recolector
//
// Responsabilidades:
//   - Obtener la lista de recolectores disponibles.
//   - Iniciar/detener el polling de ubicación cada 5 segundos.
//   - Notificar cambios de posición y errores de red.
//
// Separa completamente la lógica de negocio de la UI.
// ══════════════════════════════════════════════════════════════════

/// Estado actual del seguimiento de un recolector.
class EstadoSeguimiento {
  final UbicacionUnidad? ubicacion;
  final bool enRuta;
  final String? error;

  const EstadoSeguimiento({
    this.ubicacion,
    this.enRuta = false,
    this.error,
  });

  /// `true` si la última actualización ocurrió hace 30 segundos o menos.
  bool get conexionActiva {
    if (ubicacion == null) return false;
    final diferencia = DateTime.now().difference(ubicacion!.actualizadoEn);
    return diferencia.inSeconds <= 30;
  }

  String get estadoTexto => conexionActiva ? 'En ruta' : 'Sin conexión';
}

class SeguimientoVivoService {
  final UbicacionService _ubicacionService = UbicacionService();
  final RecolectorMonitorService _recolectorService = RecolectorMonitorService();

  Timer? _timer;
  String? _userIdActual;

  /// StreamController para que la UI reaccione a cada actualización.
  final StreamController<EstadoSeguimiento> _estadoController =
      StreamController<EstadoSeguimiento>.broadcast();

  Stream<EstadoSeguimiento> get estadoStream => _estadoController.stream;

  /// Lista todos los recolectores disponibles desde el backend.
  Future<(List<RecolectorMonitoreoModel>?, String?)> listarRecolectores() async {
    return await _recolectorService.listar();
  }

  /// Inicia el polling de ubicación cada 5 segundos para el [userId] dado.
  /// Emite eventos a través de [estadoStream].
  void iniciarSeguimiento(String userId) {
    _detenerPolling();
    _userIdActual = userId;

    // Primera consulta inmediata.
    _consultarUbicacion();

    // Polling cada 5 segundos.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      _consultarUbicacion();
    });
  }

  /// Detiene el polling activo.
  void detenerSeguimiento() {
    _detenerPolling();
    _userIdActual = null;
  }

  void _detenerPolling() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _consultarUbicacion() async {
    final userId = _userIdActual;
    if (userId == null || userId.isEmpty) return;

    try {
      final ubicacion = await _ubicacionService.obtenerUbicacionActual(userId);

      _estadoController.add(
        EstadoSeguimiento(
          ubicacion: ubicacion,
          enRuta: ubicacion != null,
        ),
      );
    } catch (e) {
      debugPrint('⚠️ Error en seguimiento vivo: $e');
      _estadoController.add(
        EstadoSeguimiento(
          error: 'No se pudo obtener la ubicación. Verifique su conexión.',
        ),
      );
    }
  }

  /// Libera recursos. Llamar en dispose().
  void dispose() {
    _detenerPolling();
    _estadoController.close();
  }
}
