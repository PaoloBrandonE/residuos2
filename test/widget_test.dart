import 'package:flutter_test/flutter_test.dart';
import 'package:my_app_residuos/models/user_models.dart';

void main() {
  group('PerfilUsuarioModel', () {
    test('fromJson mapea correctamente los campos del backend', () {
      final model = PerfilUsuarioModel.fromJson({
        'id': 'abc-123',
        'nombre': 'Juan',
        'primerApellido': 'Perez',
        'segundoApellido': 'Gomez',
        'email': 'usuario@example.invalid',
        'rol': 'Ciudadano',
        'rol_id': 9,
        'telefono': '900000000',
        'direccion': 'Av. Principal 123',
        'id_zona': 1,
        'latitud': -13.5320,
        'longitud': -71.9675,
        'activo': true,
        'fotoUrl': 'https://example.com/avatar.png',
        'created_at': '2026-01-01T00:00:00.000Z',
      });

      expect(model.id, 'abc-123');
      expect(model.nombre, 'Juan');
      expect(model.primerApellido, 'Perez');
      expect(model.segundoApellido, 'Gomez');
      expect(model.email, 'usuario@example.invalid');
      expect(model.rol, 'Ciudadano');
      expect(model.rolId, 9);
      expect(model.telefono, '900000000');
      expect(model.direccion, 'Av. Principal 123');
      expect(model.idZona, 1);
      expect(model.latitud, -13.5320);
      expect(model.longitud, -71.9675);
      expect(model.activo, isTrue);
      expect(model.fotoUrl, 'https://example.com/avatar.png');
      expect(model.createdAt, DateTime.parse('2026-01-01T00:00:00.000Z'));
    });

    test('fromJson acepta nombres alternativos usados por el backend', () {
      final model = PerfilUsuarioModel.fromJson({
        'id': 'abc-123',
        'nombre': 'Ana',
        'primer_apellido': 'Quispe',
        'segundo_apellido': 'Condori',
        'email': 'usuario@example.invalid',
        'rol': 'Recolector',
        'rol_id': 8,
        'id_zona': 2,
        'fotoUrl': 'https://example.com/ana.png',
        'created_at': '2026-02-01T00:00:00.000Z',
      });

      expect(model.nombreCompleto, 'Ana Quispe Condori');
      expect(model.rolId, 8);
      expect(model.idZona, 2);
      expect(model.fotoUrl, 'https://example.com/ana.png');
      expect(model.esRecolector, isTrue);
      expect(model.esCiudadano, isFalse);
      expect(model.esAdmin, isFalse);
    });

    test('copyWith actualiza solo los campos indicados', () {
      final model = PerfilUsuarioModel.fromJson({
        'id': 'abc-123',
        'nombre': 'Juan',
        'email': 'usuario@example.invalid',
        'rol': 'Ciudadano',
      });

      final copia = model.copyWith(nombre: 'Pedro');

      expect(copia.id, model.id);
      expect(copia.nombre, 'Pedro');
      expect(copia.email, model.email);
      expect(copia.rol, model.rol);
    });

    test('toJson serializa todos los campos', () {
      final model = PerfilUsuarioModel(
        id: 'abc-123',
        nombre: 'Juan',
        primerApellido: 'Perez',
        segundoApellido: 'Gomez',
        email: 'usuario@example.invalid',
        rol: 'Ciudadano',
        rolId: 9,
        telefono: '900000000',
        direccion: 'Av. Principal',
        activo: true,
        fotoUrl: 'https://example.com/avatar.png',
        idZona: 1,
        latitud: -13.5320,
        longitud: -71.9675,
        createdAt: DateTime.parse('2026-01-01T00:00:00.000Z'),
      );

      final json = model.toJson();

      expect(json['id'], 'abc-123');
      expect(json['nombre'], 'Juan');
      expect(json['primer_apellido'], 'Perez');
      expect(json['segundo_apellido'], 'Gomez');
      expect(json['email'], 'usuario@example.invalid');
      expect(json['rol'], 'Ciudadano');
      expect(json['rol_id'], 9);
      expect(json['id_zona'], 1);
      expect(json['fotoUrl'], 'https://example.com/avatar.png');
      expect(json['activo'], isTrue);
    });
  });
}