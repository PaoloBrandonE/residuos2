// lib/models/zona_model.dart
class ZonaModel {
  final int idZona;
  final String nombre;

  const ZonaModel({
    required this.idZona,
    required this.nombre,
  });

  factory ZonaModel.fromJson(Map<String, dynamic> json) => ZonaModel(
    idZona: json['idZona'] as int,
    nombre: json['nombre'] as String,
  );

  Map<String, dynamic> toJson() => {
    'idZona': idZona,
    'nombre': nombre,
  };
}