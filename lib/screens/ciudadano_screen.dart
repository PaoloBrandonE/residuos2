import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../services/estadisticas_service.dart';
import '../utils/role_sync_mixin.dart';
import 'login_screen.dart';
import 'Nuevo_reporte_screen.dart';
import 'reportes_screen.dart';
import 'mapa_screen.dart';
import 'perfil_screen.dart';
import 'Privacidad_screen.dart';
import 'notificaciones_screen.dart';
import 'horarios_screen.dart';

typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// CIUDADANO — Dashboard dedicado
//
//   Dashboard
//   ├── Mis reportes activos
//   ├── Reportes resueltos
//   ├── Alertas en mi zona
//   └── Próxima recolección
//
// Las cifras se piden a EstadisticasService.obtenerResumen(), el mismo
// servicio que ya usa HomeScreen. Busca "TODO: CONECTAR BASE DE DATOS"
// si necesitas agregar campos nuevos (p. ej. próxima recolección real).
// ══════════════════════════════════════════════════════════════════
class CiudadanoScreen extends StatefulWidget {
  final UserModel usuario;
  const CiudadanoScreen({super.key, required this.usuario});

  @override
  State<CiudadanoScreen> createState() => _CiudadanoScreenState();
}

class _CiudadanoScreenState extends State<CiudadanoScreen>
    with WidgetsBindingObserver, RoleSyncMixin<CiudadanoScreen> {
  static const _color = Color(0xFF4ADE80);
  final _statsService = EstadisticasService();

  bool _cargando = true;

  // ── RoleSyncMixin: expulsa al usuario si deja de ser Ciudadano
  @override
  String get rolActual => widget.usuario.rol;

  @override
  void onRolActualizado(UserModel usuarioActualizado) {
    if (!mounted) return;
    if (usuarioActualizado.rol != 'Ciudadano') {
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

  int _reportesActivos = 0;
  int _reportesResueltos = 0;
  int _alertasZona = 0;

  // TODO: CONECTAR BASE DE DATOS
  // "Próxima recolección" todavía no existe como dato real; se deja
  // como texto fijo hasta tener el endpoint de horarios por zona.
  final String _proximaRecoleccion = 'Mañana · 7:00 a. m.';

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
      _reportesActivos   = resumen['misReportes'] as int;
      // TODO: CONECTAR BASE DE DATOS
      // Reemplaza por el conteo real de reportes con estado "Resuelto"
      // para este usuario, p. ej. resumen['misReportesResueltos'].
      _reportesResueltos = (resumen['misReportesResueltos'] as int?) ?? 0;
      _alertasZona        = resumen['alertasHoy'] as int;
      _cargando = false;
    });
  }

  void _navegarA(Widget pantalla) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));

  Future<void> _irNuevoReporte() async {
    final creado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoReporteScreen(usuario: widget.usuario),
      ),
    );
    if (creado == true) _cargarResumen();
  }

  void _irHorarios() {
    _navegarA(const HorariosScreen());
  }

  void _mostrarAlertas() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🔔 $_alertasZona alertas en tu zona',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        backgroundColor: const Color(0xFFF59E0B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Mi Dashboard',
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        actions: [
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBanner(),
              const SizedBox(height: 18),
              Text('Resumen',
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 10),
              // Tarjetas de resumen - Grid con 2 columnas
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  _tarjetaStat(
                    'Reportes activos',
                    '$_reportesActivos',
                    Icons.assignment_late_outlined,
                    const Color(0xFFF59E0B),
                    onTap: () => _navegarA(ReportesScreen(usuario: widget.usuario)),
                  ),
                  _tarjetaStat(
                    'Reportes resueltos',
                    '$_reportesResueltos',
                    Icons.check_circle_outline,
                    const Color(0xFF10B981),
                    onTap: () => _navegarA(ReportesScreen(usuario: widget.usuario)),
                  ),
                  _tarjetaStat(
                    'Alertas en mi zona',
                    '$_alertasZona',
                    Icons.warning_amber_rounded,
                    const Color(0xFFEF4444),
                    onTap: _mostrarAlertas,
                  ),
                  _tarjetaStat(
                    'Próxima recolección',
                    _proximaRecoleccion,
                    Icons.schedule_rounded,
                    const Color(0xFF0EA5E9),
                    onTap: _irHorarios,
                    pequeno: true,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Accesos rápidos',
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 10),
              _tarjetaModulo(
                icono: Icons.report_problem_outlined,
                titulo: 'Nuevo reporte',
                sub: 'Reporta un punto o incidencia',
                color: const Color(0xFFF59E0B),
                onTap: _irNuevoReporte,
              ),
              const SizedBox(height: 10),
              _tarjetaModulo(
                icono: Icons.map_outlined,
                titulo: 'Mapa',
                sub: 'Puntos de recolección y rutas',
                color: const Color(0xFF0EA5E9),
                onTap: () => _navegarA(MapaScreen(usuario: widget.usuario)),
              ),
              const SizedBox(height: 10),
              _tarjetaModulo(
                icono: Icons.schedule_rounded,
                titulo: 'Horarios',
                sub: 'Ver horarios de recolección',
                color: const Color(0xFF9333EA),
                onTap: _irHorarios,
              ),
              const SizedBox(height: 10),
              _tarjetaModulo(
                icono: Icons.privacy_tip_outlined,
                titulo: 'Privacidad y datos',
                sub: 'Visibilidad, exportar o eliminar cuenta',
                color: const Color(0xFFEF4444),
                onTap: () => _navegarA(const PrivacidadScreen()),
              ),
              const SizedBox(height: 10),
              _tarjetaModulo(
                icono: Icons.person_rounded,
                titulo: 'Mi Perfil',
                sub: 'Editar perfil, avatar y contraseña',
                color: const Color(0xFF9333EA),
                onTap: () => _navegarA(PerfilScreen(usuario: widget.usuario)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_color.withOpacity(0.45), const Color(0xFF1E1B4B)],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _color.withOpacity(0.4)),
      boxShadow: [BoxShadow(color: _color.withOpacity(0.25), blurRadius: 20, offset: const Offset(0, 8))],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('CIUDADANO',
                  style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 10, letterSpacing: 2)),
              const SizedBox(height: 2),
              Text('¡Hola, ${widget.usuario.nombre}! 🌱',
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis, maxLines: 1),
              const SizedBox(height: 2),
              Text(widget.usuario.email,
                  style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 10),
                  overflow: TextOverflow.ellipsis, maxLines: 1),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.15)),
          ),
          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
        ),
      ],
    ),
  );

  Widget _tarjetaStat(
      String label,
      String valor,
      IconData icono,
      Color color, {
        VoidCallback? onTap,
        bool pequeno = false,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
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
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icono, color: color, size: 16),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.2),
                  size: 14,
                ),
              ],
            ),
            const SizedBox(height: 4),
            _cargando
                ? Container(
              width: 30,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            )
                : Text(
              valor,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: pequeno ? 11 : 16,
                fontWeight: FontWeight.w800,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.5),
                fontSize: 9,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ],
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
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titulo,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  Text(
                    sub,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 10,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.2),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}