import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

// ══════════════════════════════════════════════════════════════════
// WIDGET SEGÚN ROL — muestra contenido distinto por rol de usuario
// Ubicación: lib/widgets/common/widget_segun_rol.dart
//
// USO:
//   WidgetSegunRol(
//     contenidoAdmin        : Text('Solo admin'),
//     contenidoUsuario      : Text('Solo usuario'),
//     contenidoInvitado     : Text('Solo invitado'),
//     contenidoMunicipalidad: Text('Solo municipalidad'),
//     contenidoCiudadano    : Text('Solo ciudadano'),
//     widgetCarga           : CircularProgressIndicator(),
//     widgetPorDefecto      : Text('Sin acceso'),
//   )
// ══════════════════════════════════════════════════════════════════

// Constantes de roles definidas aquí para no depender de GuardiaRoles
const String _rolRoot                    = 'Root';
const String _rolAdministradorMunicipal  = 'Administrador Municipalidad';
const String _rolRecolector              = 'Recolector';
const String _rolCiudadano               = 'Ciudadano';

class WidgetSegunRol extends StatelessWidget {
  final Widget? contenidoAdmin;
  final Widget? contenidoUsuario;
  final Widget? contenidoInvitado;
  final Widget? contenidoMunicipalidad;
  final Widget? contenidoCiudadano;

  /// Se muestra mientras se consulta el rol (por defecto invisible)
  final Widget? widgetCarga;

  /// Se muestra si el rol no coincide con ninguna opción provista
  final Widget? widgetPorDefecto;

  const WidgetSegunRol({
    super.key,
    this.contenidoAdmin,
    this.contenidoUsuario,
    this.contenidoInvitado,
    this.contenidoMunicipalidad,
    this.contenidoCiudadano,
    this.widgetCarga,
    this.widgetPorDefecto,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _obtenerRol(),
      builder: (context, snapshot) {
        // ── Cargando ─────────────────────────────────────────
        if (snapshot.connectionState == ConnectionState.waiting) {
          return widgetCarga ?? const SizedBox.shrink();
        }

        final rol = snapshot.data;

        // ── Selección por rol ─────────────────────────────────
        if (rol == _rolRoot && contenidoAdmin != null) {
          return contenidoAdmin!;
        }
        if (rol == _rolAdministradorMunicipal && contenidoMunicipalidad != null) {
          return contenidoMunicipalidad!;
        }
        if (rol == _rolRecolector && contenidoUsuario != null) {
          return contenidoUsuario!;
        }
        if (rol == _rolCiudadano && contenidoCiudadano != null) {
          return contenidoCiudadano!;
        }

        // ── Fallback ─────────────────────────────────────────
        return widgetPorDefecto ?? contenidoCiudadano ?? const SizedBox.shrink();
      },
    );
  }

  Future<String?> _obtenerRol() async {
    final user = await AuthService().obtenerSesionActiva();
    return user?.rol;
  }
}