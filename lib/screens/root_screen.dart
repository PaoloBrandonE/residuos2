import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../utils/role_sync_mixin.dart';
import 'login_screen.dart';
import 'perfil_screen.dart';
import 'gestor_usuarios_screen.dart';

typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// ROOT — Panel del administrador general del sistema.
//
//   ROOT
//   ├── 🏛️ Gestión de Municipalidades
//   ├── 👥 Gestión de Administradores
//   ├── 👤 Perfil
//   └── 📊 Dashboard (esta pantalla)
//
// Todos los números de este dashboard son de ejemplo. Busca los
// comentarios "TODO: CONECTAR BASE DE DATOS" para saber dónde debe ir
// cada consulta real.
// ══════════════════════════════════════════════════════════════════
class RootScreen extends StatefulWidget {
  final UserModel usuario;
  const RootScreen({super.key, required this.usuario});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen>
    with WidgetsBindingObserver, RoleSyncMixin<RootScreen> {
  static const _colorRoot = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    // ✅ CORREGIDO: este panel es privilegiado (rol Root). Si el rol
    // cambia mientras la pantalla está abierta, se debe expulsar al
    // usuario de inmediato, no solo redibujar la UI.
    iniciarSincronizacionRol();
  }

  @override
  void dispose() {
    detenerSincronizacionRol();
    super.dispose();
  }

  @override
  String get rolActual => widget.usuario.rol;

  @override
  void onRolActualizado(UserModel usuarioActualizado) {
    if (!mounted) return;
    if (usuarioActualizado.rol != 'Root') {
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

  // ── TODO: CONECTAR BASE DE DATOS ─────────────────────────────
  // Reemplaza estos valores fijos por los totales reales del backend,
  // por ejemplo dentro de un initState() -> _cargarResumen() que
  // llame a tu servicio y haga setState con los datos recibidos.
  final int _totalAdministradores = 14;
  final int _totalCiudadanos = 2530;
  final int _totalRecolectores = 42;
  final int _totalReportes = 187;

  void _navegarA(Widget pantalla) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));

  void _irPerfil() => _navegarA(PerfilScreen(usuario: widget.usuario));

  void _confirmarLogout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('¿Cerrar sesión?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
        content: Text('¿Estás seguro de que deseas cerrar sesión?',
            style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar', style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: CONECTAR BASE DE DATOS
              // Aquí normalmente se llama a tu AuthService.logout()
              // antes de navegar al login.
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const LoginScreen(),
                  transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
                  transitionDuration: const Duration(milliseconds: 400),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF991B1B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Salir', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _colorRoot.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded, color: _colorRoot, size: 20),
            ),
            const SizedBox(width: 8),
            Text('Panel Root',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _colorRoot.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _colorRoot.withOpacity(0.4)),
            ),
            child: Text('ROOT',
                style: GoogleFonts.poppins(color: _colorRoot, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
          GestureDetector(
            onTap: _irPerfil,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: _colorRoot.withOpacity(0.3),
              child: Text(widget.usuario.avatar,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 20),
            color: Colors.white.withOpacity(0.55),
            tooltip: 'Cerrar sesión',
            onPressed: _confirmarLogout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBanner(),
            const SizedBox(height: 22),

            // ── 📊 Dashboard ──────────────────────────────────
            Text('Dashboard',
                style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 4),
            Text('TODO: CONECTAR BASE DE DATOS — reemplaza estos totales por datos reales',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.white.withOpacity(0.3))),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                _tarjetaStat('Administradores', '$_totalAdministradores', Icons.admin_panel_settings_rounded, const Color(0xFF9333EA)),
                _tarjetaStat('Ciudadanos', '$_totalCiudadanos', Icons.people_rounded, const Color(0xFF10B981)),
                _tarjetaStat('Recolectores', '$_totalRecolectores', Icons.local_shipping_rounded, const Color(0xFFF59E0B)),
              ],
            ),
            const SizedBox(height: 12),
            _tarjetaStat('Total de reportes', '$_totalReportes', Icons.bar_chart_rounded, const Color(0xFFEF4444), ancho: double.infinity),

            const SizedBox(height: 24),

            // ── Navegación a las otras secciones ────────────────
            Text('Gestión',
                style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 12),
            _tarjetaModulo(
              icono: Icons.admin_panel_settings_rounded,
              titulo: 'Gestión de Usuarios',
              sub: 'Listar, buscar, cambiar rol, activar/desactivar',
              color: const Color(0xFF9333EA),
              onTap: () => _navegarA(const GestorUsuariosScreen()),
            ),
            const SizedBox(height: 12),
            _tarjetaModulo(
              icono: Icons.person_rounded,
              titulo: 'Mi Perfil',
              sub: 'Editar perfil, avatar y contraseña',
              color: const Color(0xFF4ADE80),
              onTap: _irPerfil,
            ),
          ],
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
        colors: [_colorRoot.withOpacity(0.55), const Color(0xFF1E1B4B)],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _colorRoot.withOpacity(0.4)),
      boxShadow: [BoxShadow(color: _colorRoot.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
    ),
    child: Row(children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('SISTEMA', style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 11, letterSpacing: 2)),
          const SizedBox(height: 4),
          Text('¡Hola, ${widget.usuario.nombre}! 🛡️',
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis, maxLines: 1),
          const SizedBox(height: 2),
          Text(widget.usuario.email,
              style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 11),
              overflow: TextOverflow.ellipsis, maxLines: 1),
        ],
      )),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: const Icon(Icons.shield_rounded, color: Colors.white, size: 28),
      ),
    ]),
  );

  Widget _tarjetaStat(String label, String valor, IconData icono, Color color, {double? ancho}) {
    return SizedBox(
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
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
              child: Icon(icono, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(valor,
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(label,
                      style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 10.5),
                      overflow: TextOverflow.ellipsis, maxLines: 1),
                ],
              ),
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
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icono, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700)),
                  Text(sub, style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.45), fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}