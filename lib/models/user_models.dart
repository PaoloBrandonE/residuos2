import 'zona_model.dart'; // ← usamos la única definición de ZonaModel

// ═══════════════════════════════════════════════════════════════════
// MODELOS PARA GESTIÓN DE USUARIOS
// ═══════════════════════════════════════════════════════════════════

class RolModel {
  final int idRol;
  final String nombre;

  const RolModel({required this.idRol, required this.nombre});

  factory RolModel.fromJson(Map<String, dynamic> json) => RolModel(
    idRol: json['id_rol'] as int,
    nombre: json['nombre'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id_rol': idRol,
    'nombre': nombre,
  };
}

class UsuarioModel {
  final int idUsuario;
  final String nombre;
  final String apellido;
  final String correo;
  final String telefono;
  bool estado;
  final RolModel rol;
  final ZonaModel zona;
  final DateTime fechaRegistro;

  UsuarioModel({
    required this.idUsuario,
    required this.nombre,
    required this.apellido,
    required this.correo,
    required this.telefono,
    required this.estado,
    required this.rol,
    required this.zona,
    required this.fechaRegistro,
  });

  String get nombreCompleto => '$nombre $apellido';
  String get avatar => nombre.isNotEmpty ? nombre[0].toUpperCase() : 'U';

  factory UsuarioModel.fromJson(Map<String, dynamic> json) => UsuarioModel(
    idUsuario: json['id_usuario'] as int,
    nombre: json['nombre'] as String,
    apellido: json['apellido'] as String,
    correo: json['correo'] as String,
    telefono: json['telefono'] as String,
    estado: json['estado'] as bool,
    rol: RolModel.fromJson(json['rol'] as Map<String, dynamic>),
    zona: ZonaModel.fromJson(json['zona'] as Map<String, dynamic>),
    fechaRegistro: DateTime.parse(json['fecha_registro'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id_usuario': idUsuario,
    'nombre': nombre,
    'apellido': apellido,
    'correo': correo,
    'telefono': telefono,
    'estado': estado,
    'rol': rol.toJson(),
    'zona': zona.toJson(),
    'fecha_registro': fechaRegistro.toIso8601String(),
  };

  UsuarioModel copyWith({
    String? nombre,
    String? apellido,
    String? telefono,
    bool? estado,
    RolModel? rol,
    ZonaModel? zona,
  }) {
    return UsuarioModel(
      idUsuario: idUsuario,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      correo: correo,
      telefono: telefono ?? this.telefono,
      estado: estado ?? this.estado,
      rol: rol ?? this.rol,
      zona: zona ?? this.zona,
      fechaRegistro: fechaRegistro,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// MODELO PARA EL GESTOR GLOBAL DE USUARIOS (Rol Root) — tabla users
//
// Fuente principal: GET /api/users (formatUser backend)
//   id, email, rol (string), rolId (int), activo, avatarUrl, createdAt, ultimoLogin
//
// Enriquecido con GET /api/usuarios (formatLegacyUsuario):
//   nombre, apellido (primer + segundo) — para nombre completo
// ═══════════════════════════════════════════════════════════════════

class GestorUsuarioModel {
  final String id;
  final String nombreCompleto;
  final String email;
  final String rol;
  final int? rolId;
  final bool activo;
  final String? avatarUrl;
  final DateTime? fechaRegistro;
  final DateTime? ultimoLogin;

  const GestorUsuarioModel({
    required this.id,
    required this.nombreCompleto,
    required this.email,
    required this.rol,
    this.rolId,
    this.activo = true,
    this.avatarUrl,
    this.fechaRegistro,
    this.ultimoLogin,
  });

  /// Inicial del avatar (prioriza nombre, luego email)
  String get avatar {
    if (nombreCompleto.trim().isNotEmpty) {
      return nombreCompleto.trim()[0].toUpperCase();
    }
    if (email.trim().isNotEmpty) {
      return email.trim()[0].toUpperCase();
    }
    return 'U';
  }

  GestorUsuarioModel copyWith({
    String? rol,
    int? rolId,
    bool? activo,
  }) {
    return GestorUsuarioModel(
      id: id,
      nombreCompleto: nombreCompleto,
      email: email,
      rol: rol ?? this.rol,
      rolId: rolId ?? this.rolId,
      activo: activo ?? this.activo,
      avatarUrl: avatarUrl,
      fechaRegistro: fechaRegistro,
      ultimoLogin: ultimoLogin,
    );
  }

  /// Mapea formatUser (GET /api/users) → GestorUsuarioModel
  factory GestorUsuarioModel.fromUsersApi(Map<String, dynamic> json) {
    return GestorUsuarioModel(
      id: json['id']?.toString() ?? '',
      nombreCompleto: json['nombreCompleto'] ?? '',
      email: json['email'] ?? '',
      rol: json['rol'] ?? 'Ciudadano',
      rolId: (json['rolId'] ?? json['rol_id'] ?? json['roles']?['id_rol']) as int?,
      activo: json['activo'] ?? json['active'] ?? true,
      avatarUrl: json['avatarUrl'] ?? json['avatar_url'] ?? json['avatar'],
      fechaRegistro: _parseFecha(json['createdAt'] ?? json['created_at'] ?? json['fechaRegistro']),
      ultimoLogin: _parseFecha(json['ultimoLogin'] ?? json['ultimo_login']),
    );
  }

  static DateTime? _parseFecha(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

// ═══════════════════════════════════════════════════════════════════
// MODELO PARA EL PERFIL DEL USUARIO (versión simplificada)
// ═══════════════════════════════════════════════════════════════════

class PerfilUsuarioModel {
  final String id;
  final String nombre;
  final String? primerApellido;
  final String? segundoApellido;
  // Nombre completo tal cual lo entrega el backend (prioridad #1)
  final String? nombreCompletoBackend;
  final String email;
  final String rol;
  final int? rolId;
  final String? telefono;
  final String? direccion;
  final String? municipio;
  final bool activo;
  final String? fotoUrl;
  final double? latitud;
  final double? longitud;
  final int? idZona;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // ─── CONSTRUCTOR ──────────────────────────────────────────────

  const PerfilUsuarioModel({
    required this.id,
    required this.nombre,
    this.primerApellido,
    this.segundoApellido,
    this.nombreCompletoBackend,
    required this.email,
    required this.rol,
    this.rolId,
    this.telefono,
    this.direccion,
    this.municipio,
    this.activo = true,
    this.fotoUrl,
    this.latitud,
    this.longitud,
    this.idZona,
    this.createdAt,
    this.updatedAt,
  });

  // ─── GETTERS ÚTILES ──────────────────────────────────────────

  /// Prioriza el nombre_completo que manda el backend.
  /// Si no viene (o viene vacío), lo arma concatenando nombre + apellidos.
  String get nombreCompleto {
    if (nombreCompletoBackend != null &&
        nombreCompletoBackend!.trim().isNotEmpty) {
      return nombreCompletoBackend!.trim();
    }

    String completo = nombre;
    if (primerApellido != null && primerApellido!.trim().isNotEmpty) {
      completo += ' ${primerApellido!.trim()}';
    }
    if (segundoApellido != null && segundoApellido!.trim().isNotEmpty) {
      completo += ' ${segundoApellido!.trim()}';
    }
    return completo;
  }

  /// Retorna la inicial del nombre para el avatar
  String get avatar => nombre.isNotEmpty ? nombre[0].toUpperCase() : 'U';

  /// Verifica si el usuario es administrador
  bool get esAdmin => rol == 'Root' || rol == 'Administrador Municipalidad';

  /// Verifica si el usuario es recolector
  bool get esRecolector => rol == 'Recolector';

  /// Verifica si el usuario es ciudadano
  bool get esCiudadano => rol == 'Ciudadano';

  /// Verifica si el usuario tiene ubicación registrada
  bool get tieneUbicacion => latitud != null && longitud != null;

  // ─── FACTORY FROM JSON ──────────────────────────────────────

  factory PerfilUsuarioModel.fromJson(Map<String, dynamic> json) {
    return PerfilUsuarioModel(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre'] ?? json['name'] ?? '',
      primerApellido: json['primer_apellido'] ??
          json['primerApellido'] ??
          json['first_surname'],
      segundoApellido: json['segundo_apellido'] ??
          json['segundoApellido'] ??
          json['second_surname'],
      nombreCompletoBackend: json['nombre_completo'] ??
          json['nombreCompleto'] ??
          json['full_name'] ??
          json['fullName'],
      email: json['email'] ?? '',
      rol: json['rol'] ?? 'Usuario',
      rolId: json['rol_id'] as int? ?? json['rolId'] as int?,
      telefono: json['telefono'] ?? json['phone'],
      direccion: json['direccion'] ?? json['address'],
      municipio: json['municipio'] ?? json['municipality'],
      activo: json['activo'] ?? json['active'] ?? true,
      fotoUrl: json['fotoUrl'] ??
          json['avatarUrl'] ??
          json['avatar_url'] ??
          json['avatar'] ??
          json['photo_url'],
      latitud: (json['latitud'] as num?)?.toDouble() ??
          (json['latitude'] as num?)?.toDouble() ??
          (json['lat'] as num?)?.toDouble(),
      longitud: (json['longitud'] as num?)?.toDouble() ??
          (json['longitude'] as num?)?.toDouble() ??
          (json['lng'] as num?)?.toDouble(),
      idZona: json['id_zona'] as int? ?? json['idZona'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'email': email,
    'rol': rol,
    'rol_id': rolId,
    'telefono': telefono,
    'direccion': direccion,
    'municipio': municipio,
    'activo': activo,
    'fotoUrl': fotoUrl,
    'primer_apellido': primerApellido,
    'segundo_apellido': segundoApellido,
    'latitud': latitud,
    'longitud': longitud,
    'id_zona': idZona,
  };

  PerfilUsuarioModel copyWith({
    String? id,
    String? nombre,
    String? primerApellido,
    String? segundoApellido,
    String? nombreCompletoBackend,
    String? email,
    String? rol,
    int? rolId,
    String? telefono,
    String? direccion,
    String? municipio,
    bool? activo,
    String? fotoUrl,
    double? latitud,
    double? longitud,
    int? idZona,
  }) {
    return PerfilUsuarioModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      primerApellido: primerApellido ?? this.primerApellido,
      segundoApellido: segundoApellido ?? this.segundoApellido,
      nombreCompletoBackend: nombreCompletoBackend ?? this.nombreCompletoBackend,
      email: email ?? this.email,
      rol: rol ?? this.rol,
      rolId: rolId ?? this.rolId,
      telefono: telefono ?? this.telefono,
      direccion: direccion ?? this.direccion,
      municipio: municipio ?? this.municipio,
      activo: activo ?? this.activo,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      idZona: idZona ?? this.idZona,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  // ─── EQUALITY ────────────────────────────────────────────────

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PerfilUsuarioModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'PerfilUsuarioModel(id: $id, nombre: $nombreCompleto, email: $email, rol: $rol)';
  }
}
