import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../services/estadisticas_service.dart';
import '../services/auth_service.dart';
import '../utils/role_sync_mixin.dart';
import 'login_screen.dart';
import 'monitoreo_screen.dart';
import 'seguimiento_screen.dart';
import 'estadisticas_municipales_screen.dart';
import 'perfil_screen.dart';
import 'notificaciones_screen.dart';
import 'malos_trabajos_screen.dart';
import 'seguimiento_vivo_screen.dart';

typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// ADMINISTRADOR MUNICIPAL — Dashboard dedicado
//
//   Dashboard
//   ├── Reportes pendientes
//   ├── Rutas activas
//   └── Alertas hoy
//
// Las cifras se piden a EstadisticasService.obtenerResumen().
// ══════════════════════════════════════════════════════════════════
class AdminMunicipalScreen extends StatefulWidget {
  final UserModel usuario;
  const AdminMunicipalScreen({super.key, required this.usuario});

  @override
  State<AdminMunicipalScreen> createState() => _AdminMunicipalScreenState();
}

class _AdminMunicipalScreenState extends State<AdminMunicipalScreen>
    with WidgetsBindingObserver, RoleSyncMixin<AdminMunicipalScreen> {
  static const _color = Color(0xFF0EA5E9);
  final _statsService = EstadisticasService();

  bool _cargando = true;

  // ── RoleSyncMixin: expulsa al usuario si deja de ser Adm. Municipal
  @override
  String get rolActual => widget.usuario.rol;

  @override
  void onRolActualizado(UserModel usuarioActualizado) {
    if (!mounted) return;
    if (usuarioActualizado.rol != 'Administrador Municipalidad') {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
        (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Tu rol cambió a "${usuarioActualizado.rol}". Vuelve a iniciar sesión.',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  int _reportesPendientes = 0;
  int _rutasActivas = 0;
  int _alertasHoy = 0;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
    iniciarSincronizacionRol();
  }

  @override
  void dispose() {
    detenerSincronizacionRol();
    super.dispose();
  }

  Future<void> _cargarResumen() async {
    setState(() => _cargando = true);
    final resumen = await _statsService.obtenerResumen(
      emailUsuario: widget.usuario.email,
    );
    if (!mounted) return;
    setState(() {
      _rutasActivas = resumen['rutasActivas'] as int;
      _alertasHoy = resumen['alertasHoy'] as int;
      // TODO: CONECTAR BASE DE DATOS
      // Sustituye por el conteo real de reportes con estado "Pendiente".
      _reportesPendientes = (resumen['reportesPendientes'] as int?) ?? 0;
      _cargando = false;
    });
  }

  void _navegarA(Widget pantalla) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));

  Future<void> _cerrarSesion() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Dashboard Municipal',
            style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 20),
            color: Colors.white.withOpacity(0.55),
            tooltip: 'Cerrar sesión',
            onPressed: _cerrarSesion,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 20),
            color: Colors.white.withOpacity(0.55),
            onPressed: () => _navegarA(const NotificacionesScreen()),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withOpacity(0.5),
            onPressed: _cargando ? null : _cargarResumen,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _color,
        onRefresh: _cargarResumen,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBanner(),
              const SizedBox(height: 22),
              Text('Resumen municipal',
                  style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.6,
                children: [
                  _tarjetaStat('Reportes pendientes', '$_reportesPendientes',
                      Icons.pending_actions_rounded, const Color(0xFFF59E0B),
                      onTap: () =>
                          _navegarA(const EstadisticasMunicipalesScreen())),
                  _tarjetaStat('Rutas activas', '$_rutasActivas',
                      Icons.route_rounded, const Color(0xFF10B981),
                      onTap: () =>
                          _navegarA(const EstadisticasMunicipalesScreen())),
                ],
              ),
              const SizedBox(height: 12),
              _tarjetaStat('Alertas hoy', '$_alertasHoy',
                  Icons.warning_amber_rounded, const Color(0xFFEF4444),
                  ancho: double.infinity,
                  onTap: () =>
                      _navegarA(const EstadisticasMunicipalesScreen())),
              const SizedBox(height: 24),
              Text('Gestión y operación',
                  style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 12),
              _tarjetaModulo(
                icono: Icons.report_gmailerrorred_rounded,
                titulo: 'Malos trabajos',
                sub: 'Incidencias de recoleccion',
                color: const Color(0xFFEF4444),
                onTap: () => _navegarA(const MalosTrabajosScreen()),
              ),
              _tarjetaModulo(
                icono: Icons.local_shipping_rounded,
                titulo: 'Monitoreo en tiempo real',
                sub: 'Ubicación de unidades',
                color: const Color(0xFF6B21A8),
                onTap: () => _navegarA(const MonitoreoScreen()),
              ),
              const SizedBox(height: 12),
              _tarjetaModulo(
                icono: Icons.timeline_rounded,
                titulo: 'Seguimiento',
                sub: 'Historial de rutas y eventos',
                color: const Color(0xFFF59E0B),
                onTap: () => _navegarA(const SeguimientoScreen()),
              ),
              const SizedBox(height: 12),
              _tarjetaModulo(
                icono: Icons.satellite_alt_rounded,
                titulo: 'Seguimiento en Vivo',
                sub: 'Ubicación en tiempo real del recolector',
                color: const Color(0xFF0EA5E9),
                onTap: () => _navegarA(const SeguimientoVivoScreen()),
              ),
              const SizedBox(height: 12),
              _tarjetaModulo(
                icono: Icons.analytics_rounded,
                titulo: 'Estadísticas',
                sub: 'Usuarios, rutas, residuos, alertas',
                color: const Color(0xFF9333EA),
                onTap: () => _navegarA(const EstadisticasMunicipalesScreen()),
              ),
              const SizedBox(height: 12),
              _tarjetaModulo(
                icono: Icons.person_rounded,
                titulo: 'Mi Perfil',
                sub: 'Editar perfil, avatar y contraseña',
                color: const Color(0xFF4ADE80),
                onTap: () => _navegarA(PerfilScreen(usuario: widget.usuario)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_color.withOpacity(0.5), const Color(0xFF1E1B4B)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _color.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
                color: _color.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8))
          ],
        ),
        child: Row(children: [
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('MUNICIPALIDAD',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 11,
                      letterSpacing: 2)),
              const SizedBox(height: 4),
              Text('¡Hola, ${widget.usuario.nombre}! 🏛️',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
              const SizedBox(height: 2),
              Text(widget.usuario.email,
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.6), fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
            ],
          )),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.15)),
            ),
            child: const Icon(Icons.account_balance_rounded,
                color: Colors.white, size: 28),
          ),
        ]),
      );

  Widget _tarjetaStat(String label, String valor, IconData icono, Color color,
      {double? ancho, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: ancho,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icono, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _cargando
                        ? Container(
                            width: 30,
                            height: 16,
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4)))
                        : Text(valor,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                    Text(label,
                        style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 10.5),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjetaModulo({
    required IconData icono,
    required String titulo,
    required String sub,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icono, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700)),
                  Text(sub,
                      style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.45), fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}
