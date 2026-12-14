import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/user_models.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_municipal_screen.dart';
import 'widgets/admin_web_shell.dart';
import 'services/auth_service.dart';
import 'services/supabase_service.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ─── FIREBASE (compatible con web y móvil) ───────────────────
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // ignore: avoid_print
    print('✅ Firebase inicializado correctamente');

    // Inicializar servicio de notificaciones (FCM + locales)
    await NotificationService().init();
    // ignore: avoid_print
    print('✅ NotificationService inicializado');

    // Registrar handler para mensajes en background (app cerrada)
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // En web, FCM requiere configuración adicional; no bloqueamos el arranque.
    if (!kIsWeb) {
      // ignore: avoid_print
      print('📱 Modo móvil: notificaciones disponibles');
    } else {
      // ignore: avoid_print
      print('🌐 Modo web: Firebase inicializado (FCM requiere service worker)');
    }
  } catch (e) {
    // ignore: avoid_print
    print('❌ Error iniciando Firebase en ${kIsWeb ? "web" : "móvil"}: $e');
  }

  // ─── SUPABASE (opcional: no bloquea el arranque) ──────────────
  try {
    await SupabaseService.init();
    // ignore: avoid_print
    print('✅ Supabase inicializado correctamente');
  } catch (e) {
    // ignore: avoid_print
    print('❌ Error iniciando Supabase: $e');
  }

  // ─── Orientación y estilo del sistema (solo aplica a móvil/desktop) ──
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const UnsaacApp());
}

class UnsaacApp extends StatelessWidget {
  const UnsaacApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNSAAC - Gestión de Residuos',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B21A8),
          brightness: Brightness.dark,
          primary: const Color(0xFF9333EA),
          secondary: const Color(0xFFB06EF5),
          surface: const Color(0xFF1A1A2E),
          background: const Color(0xFF0D0D1A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0D0D1A),
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData.dark().textTheme,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: Colors.white.withOpacity(0.12),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Color(0xFF9333EA), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6B21A8),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 8,
            shadowColor: const Color(0xFF6B21A8).withOpacity(0.5),
          ),
        ),
      ),

      // ─── PROTECCIÓN DE RUTAS: verifica sesión activa al arrancar ──
      home: const _AuthGateway(),
    );
  }
}

/// Pantalla de arranque que decide entre Login y Home según la sesión activa.
///
/// Implementa persistencia de sesión (SharedPreferences) y protección de
/// rutas: si el usuario ya inició sesión, va directo a HomeScreen; si no,
/// al LoginScreen.
class _AuthGateway extends StatefulWidget {
  const _AuthGateway();

  @override
  State<_AuthGateway> createState() => _AuthGatewayState();
}

class _AuthGatewayState extends State<_AuthGateway> {
  final AuthService _authService = AuthService();
  bool _cargando = true;
  PerfilUsuarioModel? _usuario;

  @override
  void initState() {
    super.initState();
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    try {
      // Primero verificar si hay sesión local
      final sesionLocal = await _authService.obtenerSesionActiva();
      if (sesionLocal == null) {
        if (!mounted) return;
        setState(() {
          _usuario = null;
          _cargando = false;
        });
        return;
      }

      // Validar la sesión contra el backend.
      // Si el access token expiró, intenta renovarlo automáticamente.
      // Si el refresh token también expiró/falló, limpia la sesión.
      final usuario = await _authService.validarSesion();
      if (!mounted) return;
      setState(() {
        _usuario = usuario;
        _cargando = false;
      });
    } catch (e) {
      // ignore: avoid_print
      print('Error al verificar sesión: $e');
      if (!mounted) return;
      setState(() {
        _usuario = null;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D0D1A),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF9333EA)),
        ),
      );
    }

    if (_usuario != null) {
      // ── WEB: rol Admin Municipalidad → sidebar permanente de escritorio ──
      // Reutiliza AdminMunicipalScreen y todas las pantallas EXISTENTES del
      // flujo móvil. Solo adapta el layout con un sidebar lateral.
      if (kIsWeb && _usuario!.rol == 'Administrador Municipalidad') {
        return AdminWebShell(
          usuario: _usuario!,
          inicio: AdminMunicipalScreen(usuario: _usuario!),
        );
      }
      // ── MÓVIL (y resto de roles): comportamiento original intacto ──
      return HomeScreen(usuario: _usuario!);
    }

    return const LoginScreen();
  }
}