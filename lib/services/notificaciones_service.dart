import 'api_client.dart';

/// Modelo de notificación desde el backend.
class NotificacionModel {
  final int id;
  final String titulo;
  final String mensaje;
  final String tipo;
  final String? canal;
  final String? estado;
  bool leida;
  final DateTime createdAt;

  NotificacionModel({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    this.canal,
    this.estado,
    required this.leida,
    required this.createdAt,
  });

  factory NotificacionModel.fromJson(Map<String, dynamic> json) {
    return NotificacionModel(
      id: (json['id_notificacion'] ?? 0) as int,
      titulo: (json['titulo'] ?? '').toString(),
      mensaje: (json['mensaje'] ?? '').toString(),
      tipo: (json['tipo'] ?? '').toString(),
      canal: json['canal']?.toString(),
      estado: json['estado']?.toString(),
      leida: (json['leida'] ?? false) as bool,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  /// Texto relativo para mostrar "hace X tiempo"
  String get tiempoRelativo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} d';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }
}

/// Servicio de notificaciones para el ciudadano/recolector.
/// Endpoints: GET /api/notificaciones, PATCH /api/notificaciones/:id/leida
class NotificacionesService {
  /// Obtiene la lista de notificaciones del usuario autenticado.
  Future<(List<NotificacionModel>?, int, String?)> listarNotificaciones({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await ApiClient.get(
        '/api/notificaciones?limit=$limit&offset=$offset',
        requireAuth: true,
      );

      if (response.success) {
        final data = response.data as Map<String, dynamic>;
        final lista = (data['notificaciones'] as List?)
                ?.map((n) => NotificacionModel.fromJson(n as Map<String, dynamic>))
                .toList() ??
            [];
        final total = (data['total'] as num?)?.toInt() ?? 0;
        return (lista, total, null);
      } else {
        return (null, 0, response.error);
      }
    } catch (e) {
      return (null, 0, 'Error al cargar notificaciones: $e');
    }
  }

  /// Marca una notificación como leída.
  Future<String?> marcarLeida(int notificacionId) async {
    try {
      final response = await ApiClient.patch(
        '/api/notificaciones/$notificacionId/leida',
        body: {},
        requireAuth: true,
      );
      return response.success ? null : (response.error ?? 'Error al marcar como leída');
    } catch (e) {
      return 'Error al marcar como leída: $e';
    }
  }

  /// Marca todas las notificaciones como leídas.
  Future<String?> marcarTodasLeidas() async {
    try {
      final response = await ApiClient.patch(
        '/api/notificaciones/leidas',
        body: {},
        requireAuth: true,
      );
      return response.success ? null : (response.error ?? 'Error al marcar como leídas');
    } catch (e) {
      return 'Error al marcar como leídas: $e';
    }
  }
}