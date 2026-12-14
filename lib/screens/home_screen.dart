import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/estadisticas_service.dart';
import '../services/reporte_service.dart';
import 'login_screen.dart';
import 'monitoreo_screen.dart';
import 'reportes_screen.dart';
import 'reportes_admin_screen.dart';
import 'perfil_screen.dart';
import 'estadisticas_usuarios_screen.dart' as est_usuarios;
import 'estadisticas_rutas_screen.dart'   as est_rutas;
import 'estadisticas_residuos_screen.dart' as est_residuos;
import 'estadisticas_alertas_screen.dart'  as est_alertas;
import '../models/user_models.dart';
import '../models/reporte_model.dart';
import 'Nuevo_reporte_screen.dart';
import 'mapa_screen.dart';
import 'seguimiento_screen.dart';
import 'ajustes_screen.dart';
import 'notificaciones_screen.dart';
import 'Privacidad_screen.dart';
import 'compartir_ubicacion_screen.dart';
import 'iniciar_ruta_screen.dart';
import 'ruta_asignada_screen.dart';
import 'finalizar_ruta_screen.dart';
import '../utils/role_sync_mixin.dart';

// ── Root y sus módulos de gestión ─────────────────────────────
import 'root_screen.dart';
import 'gestor_usuarios_screen.dart';

// ── Dashboards dedicados por rol ──────────────────────────────
import 'ciudadano_screen.dart';
import 'admin_municipal_screen.dart';
import 'horarios_screen.dart';

// ── Permisos (Admin Municipalidad / Root) ──────────────────────
import 'gestion_permisos_screen.dart';
import 'ver_rutas_screen.dart';
import 'ver_reportes_completos_screen.dart';
import 'monitoreo_completo_screen.dart';

//ya se hizo
// ── Gestión de Rutas / Unidades (Admin Municipalidad / Root) ──
import 'gestion_rutas_screen.dart';
import 'gestion_unidades_screen.dart';
import 'recolector_asignado_screen.dart';

// Permite usar UserModel en lugar de PerfilUsuarioModel
typedef UserModel = PerfilUsuarioModel;

const double kWebBreakpoint = 800;

// ══════════════════════════════════════════════════════════════════
// MODELO DE ESTADÍSTICA REAL — se actualiza con datos del sistema
// ══════════════════════════════════════════════════════════════════
class _EstadisticaHome {
  final String valor;
  final String label;
  final String tendencia;
  final IconData icono;
  final Color color;
  final VoidCallback onTap;

  const _EstadisticaHome({
    required this.valor,
    required this.label,
    required this.tendencia,
    required this.icono,
    required this.color,
    required this.onTap,
  });
}

class HomeScreen extends StatefulWidget {
  final UserModel usuario;
  const HomeScreen({super.key, required this.usuario});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver, RoleSyncMixin<HomeScreen> {
  final _authService = AuthService();
  final _statsService = EstadisticasService();
  final ReporteService _reporteService = ReporteService();

  int _navIndex = 0;
  late UserModel _usuario;

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  int    _totalUsuarios    = 0;
  int    _rutasActivas     = 0;
  double _residuosMes      = 0;
  int    _alertasHoy       = 0;
  int    _misReportes      = 0;
  double _reciclajeHoy     = 0;
  String _ultimaActualizacion = '';
  String? _ultimoReporteEstado;

  // ── Actividad reciente (reportes de la zona del usuario) ──────
  List<ReporteModel> _reportesZona = [];
  bool _cargandoReportesZona = false;
  bool _cargandoStats = false;

  String get _rolNormalizado => _usuario.rol.trim().toLowerCase();

  // El backend ha usado ambos catálogos de roles durante la evolución de
  // la aplicación. Centralizar las equivalencias evita que una sesión con
  // el catálogo anterior se quede sin dashboard ni navegación.
  bool get _esRoot => _rolNormalizado == 'root';
  bool get _esAdministradorMunicipal => const {
        'administrador municipalidad',
        'administrador',
        'municipalidad',
      }.contains(_rolNormalizado);
  bool get _esOperador => _rolNormalizado == 'operador';
  bool get _esRecolector => _rolNormalizado == 'recolector';
  bool get _esOperativo => _esOperador || _esRecolector;
  bool get _esCiudadano => _rolNormalizado == 'ciudadano';
  bool get _esUsuario => _rolNormalizado == 'usuario';
  bool get _esReportante => _esCiudadano || _esUsuario;

  bool get _puedeGestionRoot => _esRoot;
  bool get _puedeGestionAdmin => _esRoot || _esAdministradorMunicipal;
  bool get _puedeVerMonitoreo => _esAdministradorMunicipal || _esRoot;
  bool get _puedeVerReportesAdmin => _esAdministradorMunicipal || _esRoot;
  bool get _puedeVerEstadisticas => _esAdministradorMunicipal || _esRoot;
  bool get _puedeCompartirUbicacion => _esOperativo;
  bool get _puedeCrearReporteCiudadano =>
      _esReportante || _esAdministradorMunicipal || _esRoot;
  bool get _puedeVerRutas => _esOperativo || _esAdministradorMunicipal || _esRoot;
  bool get _puedeGestionRutas => _esAdministradorMunicipal || _esRoot;
  bool get _puedeVerMapa => _esReportante || _esAdministradorMunicipal || _esRoot;
  bool get _puedeVerPrivacidad => _esReportante;
  bool get _puedeVerPermisos => true;

  Color get _colorRol {
    if (_esRoot) return const Color(0xFF9333EA);
    if (_esAdministradorMunicipal) return const Color(0xFF0EA5E9);
    if (_esOperativo) return const Color(0xFF10B981);
    if (_esReportante) return const Color(0xFF4ADE80);
    return const Color(0xFFF59E0B);
  }

  // URL de la foto de perfil del usuario autenticado (avatar del backend).
  String? get _fotoPerfilUrl {
    final url = _usuario.fotoUrl;
    return (url != null && url.isNotEmpty) ? url : null;
  }

  @override
  String get rolActual => _usuario.rol;

  @override
  void onRolActualizado(UserModel usuarioActualizado) {
    if (!mounted) return;
    setState(() {
      _usuario = usuarioActualizado;
      _navIndex = 0;
    });
    _actualizarEstadisticas();
    if (!_esRoot) _cargarReportesZona();
    _snack('🔄 Tu rol fue actualizado a "${usuarioActualizado.rol}"',
        const Color(0xFF2563EB));
  }

  @override
  void initState() {
    super.initState();
    _usuario = widget.usuario;
    _fadeCtrl = AnimationController(
        duration: const Duration(milliseconds: 600), vsync: this);
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut));
    _fadeCtrl.forward();
    _actualizarEstadisticas();
    if (!_esRoot) _cargarReportesZona();
    iniciarSincronizacionRol();
  }

  @override
  void dispose() {
    detenerSincronizacionRol();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _actualizarEstadisticas() async {
    setState(() => _cargandoStats = true);
    final resumen = await _statsService.obtenerResumen(
      emailUsuario: _usuario.email,
    );
    if (!mounted) return;
    setState(() {
      _totalUsuarios   = resumen['totalUsuarios'] as int;
      _rutasActivas    = resumen['rutasActivas'] as int;
      _residuosMes     = resumen['residuosMesTon'] as double;
      _alertasHoy      = resumen['alertasHoy'] as int;
      _misReportes     = resumen['misReportes'] as int;
      _ultimoReporteEstado = resumen['ultimoReporteEstado'] as String?;
      _ultimaActualizacion =
      '${TimeOfDay.now().hour.toString().padLeft(2, '0')}:'
          '${TimeOfDay.now().minute.toString().padLeft(2, '0')}';
      _cargandoStats = false;
    });
  }

  Future<void> _cargarReportesZona() async {
    setState(() => _cargandoReportesZona = true);
    try {
      final (reportes, error) =
          await _reporteService.listarActividadReciente(limite: 5);

      if (!mounted) return;

      if (error != null) {
        print('Error cargando reportes de zona: $error');
        setState(() => _reportesZona = []);
      } else {
        setState(() => _reportesZona = reportes ?? []);
      }
    } catch (e) {
      print('Error en _cargarReportesZona: $e');
      if (mounted) {
        setState(() => _reportesZona = []);
      }
    } finally {
      if (mounted) {
        setState(() => _cargandoReportesZona = false);
      }
    }
  }

  String _tiempoTranscurrido(DateTime fecha) {
    final now = DateTime.now();
    final diferencia = now.difference(fecha);

    if (diferencia.inDays > 0) {
      return 'Hace ${diferencia.inDays} día${diferencia.inDays > 1 ? 's' : ''}';
    } else if (diferencia.inHours > 0) {
      return 'Hace ${diferencia.inHours} h';
    } else if (diferencia.inMinutes > 0) {
      return 'Hace ${diferencia.inMinutes} m';
    } else {
      return 'Hace ${diferencia.inSeconds} s';
    }
  }

  void _navegarA(Widget pantalla) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    ));
  }

  void _sinPermiso() =>
      _snack('🔒 No tienes permiso para esta sección',
          const Color(0xFFEF4444));

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _irRecolectorAsignado() {
    if (_esReportante) {
      _navegarA(const RecolectorAsignadoScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irPanelRoot() {
    if (_puedeGestionRoot) {
      _navegarA(RootScreen(usuario: _usuario));
    } else {
      _sinPermiso();
    }
  }

  void _irGestionUsuarios() {
    if (_puedeGestionRoot) {
      _navegarA(const GestorUsuariosScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irGestionPermisos() {
    if (_puedeVerPermisos) {
      _navegarA(const GestionPermisosScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irMonitoreo() {
    if (_puedeVerMonitoreo || _esRoot) {
      _navegarA(const MonitoreoScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irSeguimiento() {
    if (_puedeVerMonitoreo || _esRoot) {
      _navegarA(const SeguimientoScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irReportes() {
    if (_puedeVerReportesAdmin) {
      _navegarA(const ReportesAdminScreen());
    } else if (_esReportante) {
      _navegarA(ReportesScreen(usuario: _usuario));
    } else {
      _sinPermiso();
    }
  }

  Future<void> _irNuevoReporte() async {
    if (!_puedeCrearReporteCiudadano) {
      _sinPermiso();
      return;
    }
    final creado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoReporteScreen(usuario: _usuario),
      ),
    );
    if (creado == true) {
      _snack('✅ Reporte enviado correctamente', const Color(0xFF16A34A));
      _actualizarEstadisticas();
      _cargarReportesZona();
    }
  }

  void _irMapa() {
    if (_puedeVerMapa) {
      _navegarA(MapaScreen(usuario: _usuario));
    } else {
      _sinPermiso();
    }
  }

  void _irCompartirUbicacion() {
    if (_puedeCompartirUbicacion) {
      _navegarA(CompartirUbicacionScreen(
        userId: _usuario.id,
        nombreUnidad: _usuario.nombre,
      ));
    } else {
      _sinPermiso();
    }
  }

  void _irIniciarRuta() {
    if (_esOperativo) {
      _navegarA(IniciarRutaScreen(userId: widget.usuario.id));
    } else {
      _sinPermiso();
    }
  }

  void _irRutaAsignada() {
    if (_puedeCompartirUbicacion) {
      _navegarA(const RutaAsignadaScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irFinalizarRuta() {
    if (_puedeCompartirUbicacion) {
      _navegarA(const FinalizarRutaScreen());
    } else {
      _sinPermiso();
    }
  }

  Future<void> _irPerfil() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PerfilScreen(usuario: _usuario)),
    );

    if (!mounted) return;
    final (perfil, _) = await _authService.obtenerPerfil();
    if (perfil != null && mounted) {
      setState(() => _usuario = perfil);
    }
  }

  void _irNotificaciones() => _navegarA(const NotificacionesScreen());

  void _irPrivacidad() {
    if (_puedeVerPrivacidad) {
      _navegarA(const PrivacidadScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irDashboardCiudadano() {
    if (_esReportante) {
      _navegarA(CiudadanoScreen(usuario: _usuario));
    } else {
      _sinPermiso();
    }
  }

  void _irDashboardAdminMunicipal() {
    if (_esAdministradorMunicipal) {
      _navegarA(AdminMunicipalScreen(usuario: _usuario));
    } else {
      _sinPermiso();
    }
  }

  // ── NUEVO: Gestión de Rutas ────────────────────────────────────
  void _irGestionRutas() {
    if (_puedeGestionRutas) {
      _navegarA(const GestionRutasScreen());
    } else {
      _sinPermiso();
    }
  }

  // ── NUEVO: Gestión de Unidades ─────────────────────────────────
  void _irGestionUnidades() {
    if (_puedeGestionAdmin) {
      _navegarA(const GestionUnidadesScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irEstadisticasUsuarios() {
    if (_puedeVerEstadisticas) {
      _navegarA(const est_usuarios.EstadisticasUsuariosScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irEstadisticasRutas() {
    if (_puedeVerEstadisticas) {
      _navegarA(const est_rutas.EstadisticasRutasScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irEstadisticasResiduos() {
    if (_puedeVerEstadisticas) {
      _navegarA(const est_residuos.EstadisticasResiduosScreen());
    } else {
      _sinPermiso();
    }
  }

  void _irEstadisticasAlertas() {
    if (_puedeVerEstadisticas) {
      _navegarA(const est_alertas.EstadisticasAlertasScreen());
    } else {
      _sinPermiso();
    }
  }

  // ── Logs (MVP) — Datos mock del dashboard Root ────────────────
  // Muestra únicamente los 4 registros definidos para el MVP.
  // Sin búsqueda, filtros, paginación ni conexión al backend.
  void _mostrarLogs() {
    _mostrarDialogoNotificacion(
      titulo: 'Logs',
      subtitulo: 'Registros del sistema',
      icono: Icons.warning_amber_rounded,
      color: const Color(0xFFF59E0B),
      items: [
        {
          'icono': Icons.history_rounded,
          'titulo': 'Usuario Root inició sesión.',
          'tiempo': '10:42',
          'color': const Color(0xFFF59E0B),
        },
        {
          'icono': Icons.history_rounded,
          'titulo': 'Municipalidad Cusco registrada.',
          'tiempo': '10:35',
          'color': const Color(0xFFF59E0B),
        },
        {
          'icono': Icons.history_rounded,
          'titulo': 'Administrador actualizado.',
          'tiempo': '10:12',
          'color': const Color(0xFFF59E0B),
        },
        {
          'icono': Icons.history_rounded,
          'titulo': 'Usuario deshabilitado.',
          'tiempo': '09:58',
          'color': const Color(0xFFF59E0B),
        },
      ],
    );
  }

  void _mostrarDialogoNotificacion({
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required Color color,
    required List<Map<String, dynamic>> items,
    String? accionBoton,
    VoidCallback? onAccionBoton,
  }) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icono, color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          subtitulo,
                          style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white54),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(color: Colors.white24, height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(
                    color: Colors.white10,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: (item['color'] as Color?)?.withOpacity(0.15) ??
                              color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          item['icono'] as IconData? ?? Icons.circle_rounded,
                          color: item['color'] as Color? ?? color,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        item['titulo'] as String,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        item['descripcion'] as String? ?? '',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 11,
                        ),
                      ),
                      trailing: Text(
                        item['tiempo'] as String? ?? '',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 11,
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (accionBoton != null && onAccionBoton != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      onAccionBoton();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      accionBoton,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _navegarDesdeBottomNav(int index) {
    if (_esRoot) {
      switch (index) {
        case 1: _irPerfil(); break;
        default: setState(() => _navIndex = 0);
      }
    } else if (_esAdministradorMunicipal) {
      switch (index) {
        case 1: _irReportes(); break;
        case 2: _irMonitoreo(); break;
        case 3: _irPerfil(); break;
        default: setState(() => _navIndex = 0);
      }
    } else if (_esOperativo) {
      switch (index) {
        case 1: _irIniciarRuta(); break;
        case 2: _irPerfil(); break;
        default: setState(() => _navIndex = 0);
      }
    } else if (_esReportante) {
      switch (index) {
        case 1: _irReportes(); break;
        case 2: _irPerfil(); break;
        default: setState(() => _navIndex = 0);
      }
    } else {
      if (index == 1) {
        _irPerfil();
      } else {
        setState(() => _navIndex = 0);
      }
    }
  }

  void _navegarDesdeSidebar(String ruta) {
    switch (ruta) {
      case 'dashboard':                setState(() => _navIndex = 0);       break;
      case 'monitoreo':                _irMonitoreo();                      break;
      case 'reportes':                 _irReportes();                       break;
      case 'nuevo_reporte':            _irNuevoReporte();                   break;
      case 'mapa':                     _irMapa();                           break;
      case 'perfil':                   _irPerfil();                         break;
      case 'ruta':                     _irIniciarRuta();                    break;
      case 'privacidad':               _irPrivacidad();                     break;
      case 'gestion':                  _irPanelRoot();                      break;
      case 'gestion_usuarios':         _irGestionUsuarios();                break;
      // Los cuatro accesos históricos se consolidan en el gestor global,
      // que es la única pantalla de gestión respaldada por el proyecto.
      case 'gestion_ciudadanos':
      case 'gestion_recolectores':
      case 'gestion_municipalidades':
      case 'gestion_administradores':  _irGestionUsuarios();                break;
      case 'gestion_rutas':            _irGestionRutas();                   break;
      case 'gestion_unidades':         _irGestionUnidades();                break;
      case 'iniciar_ruta':             _irIniciarRuta();                    break;
      case 'compartir_ubicacion':      _irCompartirUbicacion();             break;
      case 'ruta_asignada':            _irRutaAsignada();                   break;
      case 'finalizar_ruta':           _irFinalizarRuta();                  break;
      case 'permisos':                 _irGestionPermisos();                break;
      case 'dashboard_ciudadano':      _irDashboardCiudadano();             break;
      case 'dashboard_admin':          _irDashboardAdminMunicipal();        break;
      case 'alertas':
        _navegarA(const est_alertas.EstadisticasAlertasScreen()); break;
      case 'ajustes':
        _navegarA(const AjustesScreen()); break;
      case 'horarios':
        _navegarA(const HorariosScreen());
        break;
      case 'recolector_asignado': _irRecolectorAsignado(); break;
    }
  }

  void _confirmarLogout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('¿Cerrar sesión?',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: Colors.white)),
        content: Text('¿Estás seguro de que deseas cerrar sesión?',
            style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.6))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar',
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.5))),
          ),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _logout(); },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B21A8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Salir',
                style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esWeb = MediaQuery.of(context).size.width >= kWebBreakpoint;
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: _buildAppBar(esWeb),
      body: Stack(
        children: [
          const AnimatedBackground(),
          FadeTransition(
            opacity: _fadeAnim,
            child: esWeb ? _buildBodyWeb() : _buildBodyMovil(),
          ),
        ],
      ),
      bottomNavigationBar: esWeb ? null : _buildNavBar(),
    );
  }

  PreferredSizeWidget _buildAppBar(bool esWeb) {
    return AppBar(
      backgroundColor: Colors.white.withOpacity(0.05),
      elevation: 0,
      titleSpacing: 12,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF9333EA).withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.recycling_rounded,
                color: Color(0xFFB06EF5), size: 20),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('UNSAAC',
                    style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 2)),
                Text(_usuario.nombreCompleto,
                    style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.45)),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (esWeb) ...[
          _navChipWeb('Inicio',    'dashboard'),
          if (_puedeVerMonitoreo) _navChipWeb('Monitoreo', 'monitoreo'),
          if (!_esAdministradorMunicipal) _navChipWeb('Reportes', 'reportes'),
          if (_puedeCrearReporteCiudadano) _navChipWeb('Nuevo',     'nuevo_reporte'),
          const SizedBox(width: 4),
        ],
        if (_cargandoStats)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              width: 18, height: 18,
              child: CircularProgressIndicator(
                  color: Color(0xFFB06EF5), strokeWidth: 2),
            ),
          )
        else
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            color: Colors.white.withOpacity(0.5),
            tooltip: 'Actualizar estadísticas',
            onPressed: _actualizarEstadisticas,
          ),
        IconButton(
          icon: const Icon(Icons.notifications_outlined, size: 20),
          color: Colors.white.withOpacity(0.55),
          tooltip: 'Notificaciones',
          onPressed: _irNotificaciones,
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _colorRol.withOpacity(0.18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _colorRol.withOpacity(0.4)),
          ),
          child: Text(_usuario.rol,
              style: GoogleFonts.poppins(
                  color: _colorRol,
                  fontSize: 10,
                  fontWeight: FontWeight.w700)),
        ),
        GestureDetector(
          onTap: _irPerfil,
          child: CircleAvatar(
            radius: 16,
            backgroundColor: _colorRol.withOpacity(0.3),
            backgroundImage:
                _fotoPerfilUrl != null ? NetworkImage(_fotoPerfilUrl!) : null,
            child: _fotoPerfilUrl == null
                ? Text(_usuario.avatar,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold))
                : null,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.logout_rounded, size: 20),
          color: Colors.white.withOpacity(0.55),
          tooltip: 'Cerrar sesión',
          onPressed: _confirmarLogout,
        ),
      ],
    );
  }

  Widget _navChipWeb(String label, String ruta) => TextButton(
    onPressed: () => _navegarDesdeSidebar(ruta),
    child: Text(label,
        style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.55),
            fontSize: 12,
            fontWeight: FontWeight.w500)),
  );

  Widget _buildBodyWeb() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildSidebar(),
      Expanded(child: _buildContenidoWeb()),
    ],
  );

  Widget _buildSidebar() {
    final items = <Widget>[];
    if (_esRoot) {
      items.addAll([
        _sidebarItem({'icono': Icons.dashboard_rounded, 'label': 'Dashboard', 'ruta': 'dashboard'}),
        _sidebarItem({'icono': Icons.person_outline_rounded, 'label': 'Mi Perfil', 'ruta': 'perfil'}),
        _sidebarItem({
          'icono': Icons.dashboard_customize_rounded,
          'label': 'Panel Root',
          'ruta': 'gestion',
        }, destacado: true),
        _sidebarItem({
          'icono': Icons.admin_panel_settings_rounded,
          'label': 'Usuarios',
          'ruta': 'gestion_usuarios',
        }),
        _sidebarItem({
          'icono': Icons.account_balance_rounded,
          'label': 'Municipalidades',
          'ruta': 'gestion_municipalidades',
        }),
        _sidebarItem({
          'icono': Icons.admin_panel_settings_rounded,
          'label': 'Administradores',
          'ruta': 'gestion_administradores',
        }),
        _sidebarItem({
          'icono': Icons.admin_panel_settings_rounded,
          'label': 'Usuarios',
          'ruta': 'gestion_usuarios',
        }),
        _sidebarItem({
          'icono': Icons.route_rounded,
          'label': 'Rutas',
          'ruta': 'gestion_rutas',
        }),
        _sidebarItem({
          'icono': Icons.local_shipping_rounded,
          'label': 'Unidades',
          'ruta': 'gestion_unidades',
        }),
      ]);
    } else if (_esAdministradorMunicipal) {
      items.addAll([
        _sidebarItem({'icono': Icons.dashboard_rounded, 'label': 'Dashboard', 'ruta': 'dashboard'}),
        _sidebarItem({'icono': Icons.bar_chart_rounded, 'label': 'Reportes', 'ruta': 'reportes'}),
        _sidebarItem({'icono': Icons.local_shipping_rounded, 'label': 'Monitoreo', 'ruta': 'monitoreo'}),
        _sidebarItem({'icono': Icons.person_outline_rounded, 'label': 'Mi Perfil', 'ruta': 'perfil'}),
        _sidebarItem({
          'icono': Icons.dashboard_customize_rounded,
          'label': 'Dashboard completo',
          'ruta': 'dashboard_admin',
        }, destacado: true),
        _sidebarItem({
          'icono': Icons.local_shipping_rounded,
          'label': 'Unidades',
          'ruta': 'gestion_unidades',
        }),
        _sidebarItem({
          'icono': Icons.route_rounded,
          'label': 'Rutas',
          'ruta': 'gestion_rutas',
        }),
      ]);
    } else if (_esOperativo) {
      items.addAll([
        _sidebarItem({'icono': Icons.dashboard_rounded, 'label': 'Dashboard', 'ruta': 'dashboard'}),
        _sidebarItem({'icono': Icons.route_rounded, 'label': 'Ruta', 'ruta': 'ruta'}),
        _sidebarItem({'icono': Icons.person_outline_rounded, 'label': 'Mi Perfil', 'ruta': 'perfil'}),
      ]);
    } else if (_esReportante) {
      items.addAll([
        _sidebarItem({'icono': Icons.dashboard_rounded, 'label': 'Dashboard', 'ruta': 'dashboard'}),
        _sidebarItem({'icono': Icons.assignment_outlined, 'label': 'Recolector asignado', 'ruta': 'recolector_asignado'}),
        _sidebarItem({'icono': Icons.map_outlined, 'label': 'Mapa', 'ruta': 'mapa'}),
        _sidebarItem({
          'icono': Icons.dashboard_customize_rounded,
          'label': 'Dashboard completo',
          'ruta': 'dashboard_ciudadano',
        }, destacado: true),
        _sidebarItem({
          'icono': Icons.privacy_tip_outlined,
          'label': 'Privacidad',
          'ruta': 'privacidad',
        }),
      ]);
    } else {
      // Rol aún no reconocido: conserva un acceso seguro al perfil para que
      // una configuración nueva del backend no deje la interfaz vacía.
      items.addAll([
        _sidebarItem({'icono': Icons.dashboard_rounded, 'label': 'Dashboard', 'ruta': 'dashboard'}),
        _sidebarItem({'icono': Icons.person_outline_rounded, 'label': 'Mi Perfil', 'ruta': 'perfil'}),
      ]);
    }

    return SizedBox(
      width: 220,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          border: Border(right:
          BorderSide(color: Colors.white.withOpacity(0.07))),
        ),
        child: Column(children: [
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: GestureDetector(
              onTap: _irPerfil,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _colorRol.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _colorRol.withOpacity(0.3)),
                ),
                child: Row(children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _colorRol.withOpacity(0.3),
                    backgroundImage: _fotoPerfilUrl != null
                        ? NetworkImage(_fotoPerfilUrl!)
                        : null,
                    child: _fotoPerfilUrl == null
                        ? Text(_usuario.avatar,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_usuario.nombreCompleto,
                          style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 12,
                              fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis, maxLines: 1),
                      Text(_usuario.rol,
                          style: GoogleFonts.poppins(
                              color: _colorRol, fontSize: 10,
                              fontWeight: FontWeight.w600)),
                    ],
                  )),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: items,
            ),
          ),
          if (_ultimaActualizacion.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
              child: Text('Stats: $_ultimaActualizacion',
                  style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: Colors.white.withOpacity(0.2))),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text('v1.0.0 · UNSAAC 2025',
                style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.white.withOpacity(0.2))),
          ),
        ]),
      ),
    );
  }

  Widget _sidebarItem(Map<String, dynamic> item, {bool destacado = false}) {
    final ruta   = item['ruta'] as String;
    final activo = _navIndex == 0 && ruta == 'dashboard';
    final color  = destacado ? const Color(0xFFB06EF5) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _navegarDesdeSidebar(ruta),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: activo
                ? const Color(0xFF6B21A8).withOpacity(0.25)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: activo
                ? Border.all(color: const Color(0xFF9333EA).withOpacity(0.35))
                : null,
          ),
          child: Row(children: [
            Icon(item['icono'] as IconData,
                color: color ?? (activo
                    ? const Color(0xFFB06EF5)
                    : Colors.white.withOpacity(0.45)),
                size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Text(item['label'] as String,
                  style: GoogleFonts.poppins(
                      color: color ?? (activo
                          ? const Color(0xFFE9D5FF)
                          : Colors.white.withOpacity(0.5)),
                      fontSize: 13,
                      fontWeight: activo || destacado
                          ? FontWeight.w600 : FontWeight.w400),
                  overflow: TextOverflow.ellipsis, maxLines: 1),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildContenidoWeb() => SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    physics: const BouncingScrollPhysics(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildBanner(),
      if (!_esRoot) ...[
        const SizedBox(height: 14),
        _buildBannerRol(),
      ],
      const SizedBox(height: 20),
      _buildIndicadorActualizacion(),
      const SizedBox(height: 16),
      _buildKpisWeb(),
      const SizedBox(height: 22),
      Text('Módulos del sistema',
          style: GoogleFonts.poppins(
              fontSize: 15, fontWeight: FontWeight.w700,
              color: Colors.white)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.4,
        children: _modulosVisibles.map(_buildModuloCard).toList(),
      ),
      if (!_esRoot) ...[
        const SizedBox(height: 22),
        _buildPanelActividad(),
      ],
    ]),
  );

  Widget _buildKpisWeb() {
    final kpis = _kpisParaRol();
    return Row(
      children: kpis.asMap().entries.map((e) => Expanded(
        child: Padding(
          padding: EdgeInsets.only(right: e.key < kpis.length - 1 ? 12 : 0),
          child: _buildKpiCard(e.value),
        ),
      )).toList(),
    );
  }

  // ════════════════════════════════════════════════════════════
  // BODY MÓVIL
  // ════════════════════════════════════════════════════════════
  Widget _buildBodyMovil() => SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildBanner(),
      if (!_esRoot) ...[
        const SizedBox(height: 12),
        _buildBannerRol(),
      ],
      const SizedBox(height: 14),
      _buildIndicadorActualizacion(),
      const SizedBox(height: 12),
      ..._buildKpisMovil(),
      const SizedBox(height: 20),
      Text('Módulos',
          style: GoogleFonts.poppins(
              fontSize: 15, fontWeight: FontWeight.w700,
              color: Colors.white)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.35,
        children: _modulosVisibles.map(_buildModuloCard).toList(),
      ),
      if (!_esRoot) ...[
        const SizedBox(height: 20),
        _buildPanelActividad(),
      ],
    ]),
  );

  // ── KPIs para móvil ──────────────────────────────────────────
  List<Widget> _buildKpisMovil() {
    final kpis = _kpisParaRol();
    return kpis.map((kpi) => Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: _buildKpiCard(kpi),
    )).toList();
  }

  // ── Indicador de actualización ───────────────────────────────
  Widget _buildIndicadorActualizacion() {
    return Row(children: [
      Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          color: _cargandoStats
              ? Colors.orange
              : const Color(0xFF4ADE80),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        _cargandoStats
            ? 'Actualizando estadísticas…'
            : _ultimaActualizacion.isNotEmpty
            ? 'Datos actualizados · $_ultimaActualizacion'
            : 'Cargando datos…',
        style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.4), fontSize: 11),
      ),
      const Spacer(),
      GestureDetector(
        onTap: _cargandoStats ? null : _actualizarEstadisticas,
        child: Text('Actualizar',
            style: GoogleFonts.poppins(
                color: _cargandoStats
                    ? Colors.white.withOpacity(0.2)
                    : const Color(0xFF9333EA),
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      ),
    ]);
  }

  Widget _buildBanner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF4C1D95), Color(0xFF1E1B4B)],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.35)),
      boxShadow: [BoxShadow(
        color: const Color(0xFF4C1D95).withOpacity(0.4),
        blurRadius: 20, offset: const Offset(0, 8),
      )],
    ),
    child: Row(children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Dashboard',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 11, letterSpacing: 2)),
          const SizedBox(height: 4),
          Text('¡Hola, ${_usuario.nombreCompleto}! 👋',
              style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 18,
                  fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis, maxLines: 1),
          const SizedBox(height: 2),
          Text(_usuario.email,
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.5), fontSize: 11),
              overflow: TextOverflow.ellipsis, maxLines: 1),
        ],
      )),
      const SizedBox(width: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: const Icon(Icons.recycling_rounded,
            color: Colors.white, size: 28),
      ),
    ]),
  );

  Widget _buildBannerRol() {
    final String titulo;
    final String subtitulo;
    final IconData icono;
    if (_esAdministradorMunicipal) {
      titulo    = 'Acceso Municipalidad';
      subtitulo = 'Monitoreo, reportes y estadísticas.';
      icono     = Icons.account_balance_rounded;
    } else if (_esOperativo) {
      titulo    = 'Acceso Operativo';
      subtitulo = 'Gestiona tu ruta y comparte tu ubicación.';
      icono     = Icons.local_shipping_rounded;
    } else if (_esReportante) {
      titulo    = 'Acceso Ciudadano';
      subtitulo = 'Puedes ver y crear reportes.';
      icono     = Icons.person_rounded;
    } else {
      titulo    = 'Acceso estándar';
      subtitulo = 'Gestiona tus reportes.';
      icono     = Icons.person_rounded;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _colorRol.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _colorRol.withOpacity(0.25)),
      ),
      child: Row(children: [
        Icon(icono, color: _colorRol, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(titulo, style: GoogleFonts.poppins(
                color: _colorRol, fontSize: 12,
                fontWeight: FontWeight.w700)),
            Text(subtitulo, style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.45), fontSize: 11),
                overflow: TextOverflow.ellipsis, maxLines: 1),
          ],
        )),
        Icon(Icons.lock_outline_rounded,
            color: _colorRol.withOpacity(0.5), size: 15),
      ]),
    );
  }

  List<_EstadisticaHome> _kpisParaRol() {
    // ROOT (MVP): se eliminó "Residuos/mes" y "Alertas hoy" pasó a "Logs".
    if (_esRoot) {
      return [
        _EstadisticaHome(
          valor: '$_totalUsuarios',
          label: 'Usuarios',
          tendencia: 'real',
          icono: Icons.people_rounded,
          color: const Color(0xFF9333EA),
          onTap: _irEstadisticasUsuarios,
        ),
        _EstadisticaHome(
          valor: '$_rutasActivas',
          label: 'Rutas activas',
          tendencia: _rutasActivas > 0 ? 'activo' : 'sin datos',
          icono: Icons.route_rounded,
          color: const Color(0xFF0EA5E9),
          onTap: _irEstadisticasRutas,
        ),
        _EstadisticaHome(
          valor: '4',
          label: 'Logs',
          tendencia: 'hoy',
          icono: Icons.warning_amber_rounded,
          color: const Color(0xFFF59E0B),
          onTap: _mostrarLogs,
        ),
      ];
    }
    // ADMINISTRADOR MUNICIPAL: se mantiene el dashboard original.
    if (_esAdministradorMunicipal) {
      return [
        _EstadisticaHome(
          valor: '$_totalUsuarios',
          label: 'Usuarios',
          tendencia: 'real',
          icono: Icons.people_rounded,
          color: const Color(0xFF9333EA),
          onTap: _irEstadisticasUsuarios,
        ),
        _EstadisticaHome(
          valor: '$_rutasActivas',
          label: 'Rutas activas',
          tendencia: _rutasActivas > 0 ? 'activo' : 'sin datos',
          icono: Icons.route_rounded,
          color: const Color(0xFF0EA5E9),
          onTap: _irEstadisticasRutas,
        ),
        _EstadisticaHome(
          valor: '${_residuosMes.toStringAsFixed(1)}T',
          label: 'Residuos/mes',
          tendencia: 'mes actual',
          icono: Icons.delete_outline_rounded,
          color: const Color(0xFF10B981),
          onTap: _irEstadisticasResiduos,
        ),
        _EstadisticaHome(
          valor: '$_alertasHoy',
          label: 'Alertas hoy',
          tendencia: 'hoy',
          icono: Icons.warning_amber_rounded,
          color: const Color(0xFFF59E0B),
          onTap: _irEstadisticasAlertas,
        ),
      ];
    }
    // Ciudadano / Usuario / Invitado
    return [
      _EstadisticaHome(
        valor: '$_misReportes',
        label: 'Mis Reportes',
        tendencia: _ultimoReporteEstado != null
            ? _ultimoReporteEstado!
            : (_misReportes > 0 ? 'activos' : 'ninguno aún'),
        icono: Icons.assignment_outlined,
        color: const Color(0xFF10B981),
        onTap: _irReportes,
      ),
    ];
  }

  Widget _buildKpiCard(_EstadisticaHome stat) {
    return GestureDetector(
      onTap: stat.onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: stat.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(stat.icono, color: stat.color, size: 16),
                ),
                if (_puedeVerEstadisticas)
                  Icon(Icons.bar_chart_rounded,
                      color: stat.color.withOpacity(0.5), size: 13),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _cargandoStats
                    ? Container(
                  width: 40, height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                )
                    : Text(stat.valor,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 19,
                        fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis, maxLines: 1),
                Row(children: [
                  Expanded(
                    child: Text(stat.label,
                        style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 10),
                        overflow: TextOverflow.ellipsis, maxLines: 1),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(stat.tendencia,
                        style: GoogleFonts.poppins(
                            color: const Color(0xFF4ADE80),
                            fontSize: 9,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }

    List<Map<String, dynamic>> get _modulosVisibles {
    // ROOT (id_rol: 1) - Acceso TOTAL (MVP: solo 3 módulos)
    if (_esRoot) {
      return [
        _modulo(Icons.dashboard_customize_rounded, 'Panel Root', 'Resumen completo',
            const Color(0xFFDC2626), 'panel_root'),
        _modulo(Icons.admin_panel_settings_rounded, 'Usuarios', 'Gestor global',
            const Color(0xFF9333EA), 'gestion_usuarios'),
        _modulo(Icons.account_balance_rounded, 'Municipalidades', 'Gestión global',
            const Color(0xFF0EA5E9), 'gestion_municipalidades'),
        _modulo(Icons.admin_panel_settings_rounded, 'Administradores', 'Gestión global',
            const Color(0xFF7C3AED), 'gestion_administradores'),
        _modulo(Icons.person_rounded, 'Mi Perfil', 'Editar perfil',
            const Color(0xFF10B981), 'perfil'),
      ];
    }
    // ADMINISTRADOR MUNICIPAL (id_rol: 2)
    if (_esAdministradorMunicipal) {
      return [
        _modulo(Icons.dashboard_customize_rounded, 'Dashboard completo', 'Resumen municipal',
            const Color(0xFF0EA5E9), 'dashboard_admin'),
        _modulo(Icons.local_shipping_rounded, 'Monitoreo', 'Tiempo real',
            const Color(0xFF6B21A8), 'monitoreo'),
        _modulo(Icons.bar_chart_rounded, 'Reportes', 'Administrativos',
            const Color(0xFF10B981), 'reportes'),
        _modulo(Icons.analytics_rounded, 'Estadísticas', 'Avanzadas',
            const Color(0xFF9333EA), 'estadisticas'),
        _modulo(Icons.route_rounded, 'Rutas', 'Recolección',
            const Color(0xFFEF4444), 'rutas'),
        _modulo(Icons.directions_bus_rounded, 'Unidades', 'Flota',
            const Color(0xFFF59E0B), 'unidades'),
        _modulo(Icons.security_rounded, 'Mis Permisos', 'Ver mis permisos',
            const Color(0xFF0EA5E9), 'permisos'),
      ];
    }

    // RECOLECTOR / OPERADOR
    if (_esOperativo) {
      return [
        _modulo(Icons.play_circle_fill_rounded, 'Iniciar ruta', 'Operación',
            const Color(0xFF10B981), 'iniciar_ruta'),
        _modulo(Icons.my_location_rounded, 'Compartir ubicación', 'GPS',
            const Color(0xFF0EA5E9), 'compartir_ubicacion'),
        _modulo(Icons.route_outlined, 'Ruta asignada', 'Ver detalle',
            const Color(0xFF9333EA), 'ruta_asignada'),
        _modulo(Icons.stop_circle_rounded, 'Finalizar ruta', 'Operación',
            const Color(0xFFEF4444), 'finalizar_ruta'),
        _modulo(Icons.security_rounded, 'Mis Permisos', 'Ver mis permisos',
            const Color(0xFF10B981), 'permisos'),
      ];
    }

    // CIUDADANO / USUARIO
    if (_esReportante) {
      return [
        _modulo(Icons.dashboard_customize_rounded, 'Dashboard completo', 'Mi resumen',
            const Color(0xFF4ADE80), 'dashboard_ciudadano'),
        _modulo(Icons.assignment_outlined, 'Recolector asignado', 'Seguimiento',
            const Color(0xFF10B981), 'recolector_asignado'),
        _modulo(Icons.map_outlined, 'Mapa', 'Puntos y rutas',
            const Color(0xFF0EA5E9), 'mapa'),
        _modulo(Icons.schedule_rounded, 'Horarios', 'Recolección',
            const Color(0xFF0EA5E9), 'horarios'),
      ];
    }
    return [
      _modulo(Icons.person_rounded, 'Mi Perfil', 'Editar perfil',
          const Color(0xFFF59E0B), 'perfil'),
    ];
  }
Map<String, dynamic> _modulo(IconData icono, String titulo, String sub, Color color, String ruta) {
    return {
      'icono': icono,
      'titulo': titulo,
      'sub': sub,
      'color': color,
      'ruta': ruta,
    };
  }

  Widget _buildModuloCard(Map<String, dynamic> m) {
    final acciones = <String, VoidCallback>{
      'panel_root'             : _irPanelRoot,
      'gestion_usuarios'       : _irGestionUsuarios,
      'gestion_municipalidades': _irGestionUsuarios,
      'gestion_administradores': _irGestionUsuarios,
      'permisos' : _irGestionPermisos,
      'dashboard_admin'      : _irDashboardAdminMunicipal,
      'reportes'             : _irReportes,
      'monitoreo'            : _irMonitoreo,
      'estadisticas'         : _irEstadisticasUsuarios,
      'dashboard_ciudadano'  : _irDashboardCiudadano,
      'nuevo_reporte'        : _irNuevoReporte,
      'mapa'                 : _irMapa,
      'privacidad'           : _irPrivacidad,
      'iniciar_ruta'         : _irIniciarRuta,
      'compartir_ubicacion'  : _irCompartirUbicacion,
      'ruta_asignada'        : _irRutaAsignada,
      'finalizar_ruta'       : _irFinalizarRuta,
      // ── Conectadas a las pantallas reales ──────────────────
      'recolector_asignado': _irRecolectorAsignado,
      'rutas'                : _irGestionRutas,
      'unidades'             : _irGestionUnidades,
      'horarios': () => _navegarA(const HorariosScreen()),
      'perfil'               : _irPerfil,
    };
    final onTap = acciones[m['ruta'] as String] ??
            () => _snack('📱 ${m['titulo']}', m['color'] as Color);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: (m['color'] as Color).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(m['icono'] as IconData,
                  color: m['color'] as Color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(m['titulo'] as String,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis, maxLines: 1),
                Text(m['sub'] as String,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.45), fontSize: 10),
                    overflow: TextOverflow.ellipsis, maxLines: 1),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Panel actividad ──────────────────────────────────────────
  Widget _buildPanelActividad() {
    if (_cargandoReportesZona) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: const Center(child: CircularProgressIndicator(color: Color(0xFF9333EA), strokeWidth: 2.5)),
      );
    }

    if (_reportesZona.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          Icon(Icons.inbox_rounded, color: Colors.white.withOpacity(0.2), size: 40),
          const SizedBox(height: 8),
          Text('No hay actividad reciente en tu zona',
            style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4), fontSize: 13)),
        ]),
      );
    }

    final items = _reportesZona.take(5).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF9333EA).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.history_rounded, color: Color(0xFF9333EA), size: 16),
            ),
            const SizedBox(width: 10),
            Text('Actividad reciente', style: GoogleFonts.poppins(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            const Spacer(),
            GestureDetector(
              onTap: _cargarReportesZona,
              child: const Icon(Icons.refresh_rounded, color: Color(0xFFB06EF5), size: 18),
            ),
          ]),
          const SizedBox(height: 12),
          ...items.map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: r.estadoColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.report_problem_rounded, color: r.estadoColor, size: 14),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.tituloDisplay, style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis, maxLines: 1),
                  const SizedBox(height: 2),
                  Text(r.descripcion.length > 80 ? '${r.descripcion.substring(0, 80)}...' : r.descripcion,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.4), fontSize: 11),
                    overflow: TextOverflow.ellipsis, maxLines: 1),
                ],
              )),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: r.estadoColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(r.estado, style: GoogleFonts.poppins(
                    color: r.estadoColor, fontSize: 9, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 3),
                Text(_tiempoTranscurrido(r.createdAt),
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.35), fontSize: 10)),
              ]),
            ]),
          )),
        ],
      ),
    );
  }

  Widget _buildNavBar() {
    final items = <BottomNavigationBarItem>[];
    if (_esRoot) {
      items.addAll([
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Inicio'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Perfil'),
      ]);
    } else if (_esAdministradorMunicipal) {
      items.addAll([
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Inicio'),
        const BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), activeIcon: Icon(Icons.bar_chart_rounded), label: 'Reportes'),
        const BottomNavigationBarItem(icon: Icon(Icons.local_shipping_outlined), activeIcon: Icon(Icons.local_shipping_rounded), label: 'Monitoreo'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Perfil'),
      ]);
    } else if (_esOperativo) {
      items.addAll([
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Inicio'),
        const BottomNavigationBarItem(icon: Icon(Icons.route_rounded), activeIcon: Icon(Icons.route_rounded), label: 'Ruta'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Perfil'),
      ]);
    } else if (_esReportante) {
      items.addAll([
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Inicio'),
        const BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), activeIcon: Icon(Icons.bar_chart_rounded), label: 'Reportes'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Perfil'),
      ]);
    } else {
      items.addAll([
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: 'Inicio'),
        const BottomNavigationBarItem(icon: Icon(Icons.person_outline_rounded), activeIcon: Icon(Icons.person_rounded), label: 'Perfil'),
      ]);
    }
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F1F),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.07), width: 1)),
      ),
      child: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: _navegarDesdeBottomNav,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: const Color(0xFF9333EA),
        unselectedItemColor: Colors.white.withOpacity(0.3),
        selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 10),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
        items: items,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// FONDO ANIMADO
// ══════════════════════════════════════════════════════════════════
class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({super.key});
  @override State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}
class _AnimatedBackgroundState extends State<AnimatedBackground>
    with TickerProviderStateMixin {
  late AnimationController _c1, _c2, _c3;
  @override void initState() {
    super.initState();
    _c1 = AnimationController(vsync: this,
        duration: const Duration(seconds: 9))..repeat(reverse: true);
    _c2 = AnimationController(vsync: this,
        duration: const Duration(seconds: 13))..repeat(reverse: true);
    _c3 = AnimationController(vsync: this,
        duration: const Duration(seconds: 7))..repeat(reverse: true);
  }
  @override void dispose() {
    _c1.dispose(); _c2.dispose(); _c3.dispose(); super.dispose();
  }
  @override Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_c1, _c2, _c3]),
    builder: (_, __) => CustomPaint(
      size: MediaQuery.of(context).size,
      painter: _BgPainter(t1: _c1.value, t2: _c2.value, t3: _c3.value),
    ),
  );
}
class _BgPainter extends CustomPainter {
  final double t1, t2, t3;
  _BgPainter({required this.t1, required this.t2, required this.t3});
  @override void paint(Canvas canvas, Size size) {
    canvas.drawRect(Rect.fromLTWH(0,0,size.width,size.height),
        Paint()..color = const Color(0xFF0D0D1A));
    _orb(canvas, Offset(size.width*(.15+t1*.35), size.height*(.08+t1*.18)),
        size.width*.60, const Color(0xFF6B21A8), .38);
    _orb(canvas, Offset(size.width*(.75-t2*.25), size.height*(.55+t2*.22)),
        size.width*.65, const Color(0xFF312E81), .45);
    _orb(canvas, Offset(size.width*(.82+t3*.12), size.height*(.22-t3*.12)),
        size.width*.38, const Color(0xFF064E3B), .30);
    _orb(canvas, Offset(size.width*(.05-t1*.05), size.height*(.75+t3*.15)),
        size.width*.40, const Color(0xFF7C1E6A), .22);
  }
  void _orb(Canvas c, Offset center, double r, Color color, double op) {
    c.drawCircle(center, r, Paint()
      ..shader = RadialGradient(
        colors: [color.withOpacity(op), color.withOpacity(op*.5),
          color.withOpacity(0)],
        stops: const [0, .5, 1],
      ).createShader(Rect.fromCircle(center: center, radius: r)));
  }
  @override bool shouldRepaint(_BgPainter o) =>
      o.t1 != t1 || o.t2 != t2 || o.t3 != t3;
}
