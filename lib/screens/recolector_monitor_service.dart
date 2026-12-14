import '../services/api_client.dart';

class RecolectorMonitoreoModel {
  final String id;
  final String nombre;
  final String email;
  final bool activo;
  final String? avatarUrl;
  final double? latitud;
  final double? longitud;
  final DateTime? actualizadaEn;

  const RecolectorMonitoreoModel({
    required this.id,
    required this.nombre,
    required this.email,
    required this.activo,
    this.avatarUrl,
    this.latitud,
    this.longitud,
    this.actualizadaEn,
  });

  bool get tieneUbicacion => latitud != null && longitud != null;

  factory RecolectorMonitoreoModel.fromJson(Map<String, dynamic> json) {
    final ubicacion = json['ubicacion'] as Map<String, dynamic>?;
    return RecolectorMonitoreoModel(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? 'Recolector sin nombre',
      email: json['email']?.toString() ?? '',
      activo: json['activo'] != false,
      avatarUrl: json['avatarUrl']?.toString(),
      latitud: (ubicacion?['latitud'] as num?)?.toDouble(),
      longitud: (ubicacion?['longitud'] as num?)?.toDouble(),
      actualizadaEn: ubicacion?['actualizadaEn'] != null
          ? DateTime.tryParse(ubicacion!['actualizadaEn'].toString())
          : null,
    );
  }
}

class RecolectorMonitorService {
  Future<(List<RecolectorMonitoreoModel>?, String?)> listar() async {
    try {
      final response = await ApiClient.get('/api/recolectores', requireAuth: true);
      if (!response.success) return (null, response.error);
      final data = response.data as Map?;
      final items = (data?['recolectores'] as List? ?? [])
          .map((item) => RecolectorMonitoreoModel.fromJson(
              Map<String, dynamic>.from(item as Map)))
          .toList();
      return (items, null);
    } catch (e) {
      return (null, 'Error al cargar recolectores: $e');
    }
  }
}
