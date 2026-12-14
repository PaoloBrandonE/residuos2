import 'dart:async';
import 'package:flutter/material.dart';
import '../models/user_models.dart';
import '../services/auth_service.dart';

typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// RoleSyncMixin
//
// PROBLEMA QUE RESUELVE
// ----------------------
// El rol del usuario se leía UNA sola vez en el login y quedaba
// "congelado" dentro del objeto `PerfilUsuarioModel` que cada
// pantalla recibía por constructor (`widget.usuario`). Si desde
// Supabase se cambiaba `rol_id` en caliente (por ejemplo de
// Ciudadano a Administrador Municipalidad), la sesión activa en el
// teléfono nunca se enteraba: el objeto en memoria seguía siendo el
// mismo hasta que el usuario cerraba sesión y volvía a iniciarla.
//
// SOLUCIÓN
// ----------------------
// Cualquier State que use este mixin revalida el perfil (incluido el
// rol) contra el backend:
//   • cada vez que la app vuelve a primer plano (onResume)
//   • cada [intervaloSincronizacionRol] mientras la pantalla está
//     visible, como respaldo si el usuario nunca minimiza la app.
//
// Si el rol devuelto por el backend cambió, se llama a
// [onRolActualizado] para que CADA pantalla decida qué hacer:
//   • HomeScreen: actualiza su usuario en memoria y se redibuja
//     (los getters _esRoot/_esCiudadano/etc. cambian solos).
//   • RootScreen / AdminMunicipalScreen / CiudadanoScreen: si el
//     usuario ya no tiene el rol requerido para esa pantalla, lo
//     saca de inmediato (estas son pantallas privilegiadas y no
//     deben quedarse abiertas con permisos vencidos).
//
// NOTA IMPORTANTE (léase antes de usar en producción):
// Este mixin usa *sondeo* (polling) sobre `AuthService.obtenerPerfil()`
// -> GET /api/auth/me, que YA existe y ya funciona en el proyecto, por
// lo que es seguro reutilizarlo tal cual. Es la opción más robusta
// dado que la autenticación pasa por un backend propio y no por
// `supabase.auth`, así que no hay una sesión de Supabase Auth activa
// desde la que suscribirse directamente a Realtime/RLS. Si en el
// futuro el login pasa a usar Supabase Auth de forma nativa, este
// mixin se puede reemplazar por una suscripción Realtime a la fila
// del usuario en la tabla `usuario` (ver recomendaciones al final del
// resumen) para que el cambio de rol se refleje al instante en lugar
// de cada [intervaloSincronizacionRol].
// ══════════════════════════════════════════════════════════════════
mixin RoleSyncMixin<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  final AuthService _roleSyncAuthService = AuthService();
  Timer? _roleSyncTimer;
  bool _roleSyncBusy = false;

  /// Rol que la pantalla tiene actualmente en memoria.
  String get rolActual;

  /// Se dispara SOLO cuando el rol que devuelve el backend es
  /// distinto al que la pantalla tiene en memoria.
  void onRolActualizado(UserModel usuarioActualizado);

  /// 25s: balance entre "casi tiempo real" y no saturar el backend.
  Duration get intervaloSincronizacionRol => const Duration(seconds: 25);

  void iniciarSincronizacionRol() {
    WidgetsBinding.instance.addObserver(this);
    _roleSyncTimer = Timer.periodic(
      intervaloSincronizacionRol,
          (_) => verificarRolAhora(),
    );
  }

  void detenerSincronizacionRol() {
    WidgetsBinding.instance.removeObserver(this);
    _roleSyncTimer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      verificarRolAhora();
    }
  }

  /// Público por si alguna pantalla quiere forzar la revalidación
  /// manualmente (por ejemplo, en un botón de refrescar).
  Future<void> verificarRolAhora() async {
    if (_roleSyncBusy || !mounted) return;
    _roleSyncBusy = true;
    try {
      final (usuario, error) = await _roleSyncAuthService.obtenerPerfil();
      if (!mounted || usuario == null || error != null) return;
      if (usuario.rol != rolActual) {
        onRolActualizado(usuario);
      }
    } catch (_) {
      // Silencioso a propósito: un error transitorio de red no debe
      // interrumpir al usuario. Se reintenta en el siguiente ciclo.
    } finally {
      _roleSyncBusy = false;
    }
  }
}