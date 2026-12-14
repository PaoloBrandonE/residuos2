import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_client.dart';

// ══════════════════════════════════════════════════════════════════
// Modelo: última posición conocida de un recolector
// Tabla oficial: ubicaciones_recolector (según basedatosact.txt)
// ══════════════════════════════════════════════════════════════════
class UbicacionUnidad {
  final String userId;       // uuid del usuario (conductor/recolector)
  final double lat;
  final double lng;
  final DateTime actualizadoEn;

  UbicacionUnidad({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.actualizadoEn,
  });

  factory UbicacionUnidad.fromMap(Map<String, dynamic> map) {
    return UbicacionUnidad(
      userId: (map['user_id'] ?? '').toString(),
      lat: (map['latitud'] as num?)?.toDouble() ?? 0.0,
      lng: (map['longitud'] as num?)?.toDouble() ?? 0.0,
      actualizadoEn: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : DateTime.now(),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Servicio: ubicación en tiempo real de recolectores
// - ESCRITURA: via ApiClient → POST /api/recolectores/ubicacion
// - LECTURA (espectador): via Supabase Realtime → ubicaciones_recolector
// ══════════════════════════════════════════════════════════════════
class UbicacionService {
  final SupabaseClient _client = Supabase.instance.client;
  static const String _tabla = 'ubicaciones_recolector';

  // ── Throttling ─────────────────────────────────────────────────
  static const int _minIntervalMs = 5000;
  static const double _minDistanciaMts = 10.0;
  static const int _heartbeatMs = 30000;

  String?    _ultimaUserId;
  double?    _ultimaLat;
  double?    _ultimaLng;
  DateTime?  _ultimoEnvio;

  RealtimeChannel? _canal;

  // ── LADO CONDUCTOR (escritura vía API backend) ─────────────────

  /// Publica/actualiza la posición del recolector usando
  /// POST /api/recolectores/ubicacion (backend → ubicaciones_recolector).
  /// Incluye throttling interno:
  ///   - No envía si pasaron menos de [_minIntervalMs] desde el último envío.
  ///   - No envía si la distancia desde la última posición es menor a
  ///     [_minDistanciaMts] (a menos que pasen más de 30s como heartbeat).
  Future<String?> actualizarUbicacion({
    required String userId,
    required double lat,
    required double lng,
  }) async {
    // ── Throttle por tiempo ────────────────────────────────────
    final ahora = DateTime.now();
    final msDesdeUltimo = _ultimoEnvio == null
        ? double.infinity
        : ahora.difference(_ultimoEnvio!).inMilliseconds.toDouble();

    if (msDesdeUltimo < _minIntervalMs) {
      return null;
    }

    // ── Throttle por distancia ─────────────────────────────────
    if (_ultimaUserId == userId &&
        _ultimaLat != null &&
        _ultimaLng != null) {
      final delta = _calcularDistancia(_ultimaLat!, _ultimaLng!, lat, lng);
      final pasaronHeartbeat = msDesdeUltimo >= _heartbeatMs;
      if (delta < _minDistanciaMts && !pasaronHeartbeat) {
        return null;
      }
    }

    // ── Enviar vía backend API ─────────────────────────────────
    try {
      final response = await ApiClient.post(
        '/api/recolectores/ubicacion',
        body: {
          'latitud': lat,
          'longitud': lng,
        },
        requireAuth: true,
      );

      if (response.success) {
        _ultimaUserId = userId;
        _ultimaLat = lat;
        _ultimaLng = lng;
        _ultimoEnvio = ahora;
        return null;
      } else {
        return response.error ?? 'Error al enviar ubicación';
      }
    } catch (e) {
      return 'No se pudo actualizar la ubicación: $e';
    }
  }

  /// Distancia Haversine aproximada entre dos coordenadas (en metros).
  double _calcularDistancia(double lat1, double lng1, double lat2, double lng2) {
    const int R = 6371000;
    final dLat = (lat2 - lat1) * (math.pi / 180);
    final dLng = (lng2 - lng1) * (math.pi / 180);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) * math.sin(dLng / 2);
    return R * 2 * math.asin(math.sqrt(a));
  }

  // ── LADO ESPECTADOR (lectura vía Supabase Realtime) ──────────

  /// Trae la última posición conocida (una sola vez, sin suscripción).
  Future<UbicacionUnidad?> obtenerUbicacionActual(String userId) async {
    try {
      final data = await _client
          .from(_tabla)
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (data == null) return null;
      return UbicacionUnidad.fromMap(data);
    } catch (e) {
      return null;
    }
  }

  /// Se suscribe en tiempo real a los cambios de posición de un recolector.
  /// Llama a [onCambio] cada vez que el recolector actualiza su ubicación.
  /// Recuerda llamar [detenerEscucha] en el dispose() de tu pantalla.
  void escucharUbicacion({
    required String userId,
    required void Function(UbicacionUnidad ubicacion) onCambio,
  }) {
    _canal = _client
        .channel('ubicacion_recolector_$userId')
        .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: _tabla,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: userId,
      ),
      callback: (payload) {
        final nuevo = payload.newRecord;
        if (nuevo.isNotEmpty) {
          onCambio(UbicacionUnidad.fromMap(nuevo));
        }
      },
    )
        .subscribe();
  }

  /// Cancela la suscripción activa. Llamar en dispose().
  Future<void> detenerEscucha() async {
    if (_canal != null) {
      await _client.removeChannel(_canal!);
      _canal = null;
    }
  }
}