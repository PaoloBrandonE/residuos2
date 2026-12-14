import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../services/auth_service.dart';
import '../screens/login_screen.dart';
// Reutilizamos las pantallas EXISTENTES del Admin (no se crean nuevas).
import '../screens/malos_trabajos_screen.dart';
import '../screens/monitoreo_screen.dart';
import '../screens/seguimiento_screen.dart';
import '../screens/estadisticas_municipales_screen.dart';
import '../screens/notificaciones_screen.dart';
import '../screens/perfil_screen.dart';
import '../screens/ajustes_screen.dart';
import '../screens/gestion_unidades_screen.dart';
import '../screens/horarios_screen.dart';
import '../screens/seguimiento_vivo_screen.dart';

/// Shell Web del Administrador Municipal — sidebar permanente + AppBar superior.
/// Solo adapta el layout para escritorio usando las pantallas existentes.
class AdminWebShell extends StatefulWidget {
  final PerfilUsuarioModel usuario;
  final Widget inicio;

  const AdminWebShell({
    super.key,
    required this.usuario,
    required this.inicio,
  });

  @override
  State<AdminWebShell> createState() => _AdminWebShellState();
}

class _AdminWebShellState extends State<AdminWebShell> {
  late PerfilUsuarioModel _usuario;
  int _indiceActual = 0;
  final List<Widget> _pantallas = [];

  static const _etiquetas = [
    'Dashboard',
    'Malos Trabajos',
    'Monitoreo en Tiempo Real',
    'Seguimiento',
    'Seguimiento en Vivo',
    'Estadisticas Municipales',
    'Notificaciones',
    'Mi Perfil',
    'Ajustes',
    'Gestion de Unidades',
    'Horarios',
  ];

  @override
  void initState() {
    super.initState();
    _usuario = widget.usuario;
    _pantallas.addAll([
      widget.inicio, // 0: Dashboard
      const MalosTrabajosScreen(), // 1: Malos trabajos
      const MonitoreoScreen(), // 2: Monitoreo
      const SeguimientoScreen(), // 3: Seguimiento
      const SeguimientoVivoScreen(), // 4: Seguimiento en Vivo
      const EstadisticasMunicipalesScreen(), // 5: Estadisticas
      const NotificacionesScreen(), // 6: Notificaciones
      PerfilScreen(usuario: _usuario), // 7: Mi Perfil
      const AjustesScreen(), // 8: Ajustes
      const GestionUnidadesScreen(), // 9: Gestion de Unidades
      const HorariosScreen(), // 10: Horarios
    ]);
  }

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
    final ancho = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildAppBarSuperior(ancho),
                Expanded(child: _pantallas[_indiceActual]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarSuperior(double ancho) {
    const color = Color(0xFF0EA5E9);
    final titulo = _indiceActual < _etiquetas.length
        ? _etiquetas[_indiceActual]
        : 'Administrador Municipal';

    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: ancho >= 1920 ? 44 : 28),
      decoration: const BoxDecoration(
        color: Color(0xFF12122A),
        border: Border(bottom: BorderSide(color: Color(0xFF1E1B4B), width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titulo,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_rounded,
                    color: Color(0xFF0EA5E9), size: 16),
                const SizedBox(width: 6),
                Text(
                  'MUNICIPALIDAD',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF0EA5E9),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    const color = Color(0xFF0EA5E9);
    final items = [
      _SidebarItem('Dashboard', Icons.dashboard_rounded, 0),
      _SidebarItem('Malos trabajos', Icons.report_gmailerrorred_rounded, 1),
      _SidebarItem('Monitoreo', Icons.local_shipping_rounded, 2),
      _SidebarItem('Seguimiento', Icons.timeline_rounded, 3),
      _SidebarItem('Seguimiento en Vivo', Icons.satellite_alt_rounded, 4),
      _SidebarItem('Estadisticas', Icons.analytics_rounded, 5),
      _SidebarItem('Notificaciones', Icons.notifications_rounded, 6),
      _SidebarItem('Mi Perfil', Icons.person_rounded, 7),
      _SidebarItem('Ajustes', Icons.settings_rounded, 8),
      _SidebarItem('Gestion Unidades', Icons.local_shipping_rounded, 9),
      _SidebarItem('Horarios', Icons.schedule_rounded, 10),
    ];

    return Container(
      width: 260,
      color: const Color(0xFF12122A),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withOpacity(0.3),
                  backgroundImage: _usuario.fotoUrl != null
                      ? NetworkImage(_usuario.fotoUrl!)
                      : null,
                  child: _usuario.fotoUrl == null
                      ? Text(_usuario.nombre.isNotEmpty
                          ? _usuario.nombre[0].toUpperCase()
                          : 'A')
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _usuario.nombre,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      Text(
                        'Administrador Municipalidad',
                        style: GoogleFonts.poppins(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (final item in items) _buildNavButton(item, color),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _cerrarSesion,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Cerrar sesion'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side: const BorderSide(color: Color(0xFFEF4444), width: 1),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton(_SidebarItem item, Color color) {
    final activo = _indiceActual == item.indice;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _indiceActual = item.indice),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: activo ? color.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: activo ? Border.all(color: color.withOpacity(0.3)) : null,
          ),
          child: Row(
            children: [
              Icon(
                item.icono,
                size: 18,
                color: activo ? color : Colors.white54,
              ),
              const SizedBox(width: 12),
              Text(
                item.etiqueta,
                style: GoogleFonts.poppins(
                  color: activo ? Colors.white : Colors.white60,
                  fontSize: 12.5,
                  fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarItem {
  final String etiqueta;
  final IconData icono;
  final int indice;
  const _SidebarItem(this.etiqueta, this.icono, this.indice);
}