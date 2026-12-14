// lib/models/reporte_model.dart
import 'package:flutter/material.dart';
// NO importar ZonaModel aquí

class ReporteModel {
  final int idReporte;
  final String? titulo;
  final String descripcion;
  final String zonaStr;  // "zona" from backend, kept as zonaStr to avoid conflict with zona field
  final double latitud;
  final double longitud;
  final String? fotoUrl;
  final String estado;
  final DateTime createdAt;
  final String? zona;
  final String? userId;
  final String? resueltoPor;

  const ReporteModel({
    required this.idReporte,
    this.titulo,
    required this.descripcion,
    required this.zonaStr,
    required this.latitud,
    required this.longitud,
    this.fotoUrl,
    required this.estado,
    required this.createdAt,
    this.zona,
    this.userId,
    this.resueltoPor,
  });

  String get tituloDisplay =>
      (titulo != null && titulo!.trim().isNotEmpty) ? titulo!.trim() : 'Reporte sin título';

  /// Backward-compatible alias for zonaStr
  String get distrito => zonaStr;

  String get direccionDisplay => '$zonaStr · $latitud, $longitud';

  Color get estadoColor {
    switch (estado) {
      case 'En Proceso':
        return const Color(0xFF0EA5E9);
      case 'Resuelto':
        return const Color(0xFF10B981);
      case 'Rechazado':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  factory ReporteModel.fromJson(Map<String, dynamic> json) {
    // Backend returns "zona" as the district name (string from zonas.nombre)
    // and "zonaId" as the numeric id. We map zona → zonaStr and also read
    // "distrito" as fallback for compatibility.
    final zona = json['zona'] as String? ?? '';
    final distrito = json['distrito'] as String? ?? '';
    final zonaDisplay = zona.isNotEmpty ? zona : distrito;

    return ReporteModel(
      idReporte: json['idReporte'] is int
          ? json['idReporte'] as int
          : int.tryParse(json['idReporte'].toString()) ?? 0,
      titulo: json['titulo'] as String?,
      descripcion: json['descripcion'] as String? ?? '',
      zonaStr: zonaDisplay,
      latitud: (json['latitud'] != null)
          ? (json['latitud'] as num).toDouble()
          : 0.0,
      longitud: (json['longitud'] != null)
          ? (json['longitud'] as num).toDouble()
          : 0.0,
      fotoUrl: json['fotoUrl'] as String? ?? json['foto_url'] as String?,
      estado: json['estado'] as String? ?? 'Pendiente',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      zona: json['zona'] as String? ?? json['distrito'] as String?,
      userId: json['userId'] as String? ?? json['user_id'] as String?,
      resueltoPor: json['resueltoPor'] as String? ?? json['resuelto_por'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'idReporte': idReporte,
    'titulo': titulo,
    'descripcion': descripcion,
    'distrito': zonaStr,
    'latitud': latitud,
    'longitud': longitud,
    'fotoUrl': fotoUrl,
    'estado': estado,
    'createdAt': createdAt.toIso8601String(),
    'zona': zona,
    'userId': userId,
    'resueltoPor': resueltoPor,
  };
}