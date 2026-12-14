import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../widgets/roles/widgets_admin.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA DE DETALLE DE USUARIO
// Ubicación: lib/screens/detalle_usuario_screen.dart
// Responsabilidad: Mostrar detalles completos de un usuario con opciones
// de activar/desactivar
// ══════════════════════════════════════════════════════════════════

class DetalleUsuarioScreen extends StatefulWidget {
  final UsuarioModel usuario;
  final VoidCallback onDeshabilitar;
  final VoidCallback onHabilitar;

  const DetalleUsuarioScreen({
    super.key,
    required this.usuario,
    required this.onDeshabilitar,
    required this.onHabilitar,
  });

  @override
  State<DetalleUsuarioScreen> createState() => _DetalleUsuarioScreenState();
}

class _DetalleUsuarioScreenState extends State<DetalleUsuarioScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut));
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Color get _colorRol {
    switch (widget.usuario.rol.nombre) {
      case 'ADMIN':
        return const Color(0xFF9333EA);
      case 'MUNICIPALIDAD':
        return const Color(0xFF0EA5E9);
      case 'USUARIO':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  IconData get _iconoRol {
    switch (widget.usuario.rol.nombre) {
      case 'ADMIN':
        return Icons.admin_panel_settings_rounded;
      case 'MUNICIPALIDAD':
        return Icons.account_balance_rounded;
      case 'USUARIO':
        return Icons.person_rounded;
      default:
        return Icons.person_outline_rounded;
    }
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day}/${fecha.month}/${fecha.year} - ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }

  void _mostrarSnack(String mensaje, {bool esError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
        ),
        backgroundColor:
            esError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildHeaderUsuario(),
              const SizedBox(height: 24),
              _buildSeccionContacto(),
              const SizedBox(height: 20),
              _buildSeccionRolZona(),
              const SizedBox(height: 20),
              _buildSeccionFechas(),
              const SizedBox(height: 24),
              _buildSeccionAcciones(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white.withOpacity(0.05),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Detalles del Usuario',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      centerTitle: false,
      actions: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: widget.usuario.estado
                  ? const Color(0xFF10B981).withOpacity(0.15)
                  : const Color(0xFFEF4444).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.usuario.estado
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.usuario.estado ? 'Activo' : 'Inactivo',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: widget.usuario.estado
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderUsuario() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _colorRol.withOpacity(0.15),
            _colorRol.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _colorRol.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: _colorRol.withOpacity(0.2),
            child: Text(
              widget.usuario.avatar,
              style: GoogleFonts.poppins(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: _colorRol,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.usuario.nombreCompleto,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.usuario.correo,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_iconoRol, color: _colorRol, size: 16),
              const SizedBox(width: 6),
              Text(
                widget.usuario.rol.nombre,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _colorRol,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSeccionContacto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'INFORMACIÓN DE CONTACTO',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.5),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        _tarjetaInfo(
          icono: Icons.email_outlined,
          titulo: 'Correo Electrónico',
          valor: widget.usuario.correo,
          color: const Color(0xFF60A5FA),
        ),
        const SizedBox(height: 10),
        _tarjetaInfo(
          icono: Icons.phone_outlined,
          titulo: 'Teléfono',
          valor: widget.usuario.telefono,
          color: const Color(0xFF10B981),
        ),
      ],
    );
  }

  Widget _buildSeccionRolZona() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ORGANIZACIÓN',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.5),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        _tarjetaInfo(
          icono: Icons.shield_outlined,
          titulo: 'Rol',
          valor: widget.usuario.rol.nombre,
          color: _colorRol,
        ),
        const SizedBox(height: 10),
        _tarjetaInfo(
          icono: Icons.location_on_outlined,
          titulo: 'Zona Asignada',
          valor: widget.usuario.zona.nombre,
          color: const Color(0xFF0EA5E9),
        ),
      ],
    );
  }

  Widget _buildSeccionFechas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'REGISTRO Y AUDITORÍA',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.5),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        _tarjetaInfo(
          icono: Icons.calendar_today_outlined,
          titulo: 'Fecha de Registro',
          valor: _formatearFecha(widget.usuario.fechaRegistro),
          color: const Color(0xFFFBBF24),
        ),
        const SizedBox(height: 10),
        _tarjetaInfo(
          icono: Icons.verified_outlined,
          titulo: 'ID Usuario',
          valor: '#${widget.usuario.idUsuario}',
          color: Colors.white.withOpacity(0.4),
        ),
      ],
    );
  }

  Widget _buildSeccionAcciones() {
    final activo = widget.usuario.estado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ACCIONES',
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.5),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        if (activo)
          _botonAccion(
            icono: Icons.block_rounded,
            titulo: 'Desactivar Usuario',
            descripcion: 'Este usuario no podrá iniciar sesión',
            color: const Color(0xFFEF4444),
            onTap: () {
              _mostrarDialogoConfirmacion(
                titulo: 'Desactivar usuario',
                mensaje:
                    '¿Está seguro de que desea desactivar a ${widget.usuario.nombreCompleto}? No podrá iniciar sesión.',
                botones: [
                  ('Cancelar', null),
                  ('Desactivar', () {
                    Navigator.pop(context);
                    widget.onDeshabilitar();
                    _mostrarSnack(
                      '${widget.usuario.nombreCompleto} fue desactivado',
                    );
                    Future.delayed(const Duration(milliseconds: 500), () {
                      Navigator.pop(context);
                    });
                  }),
                ],
              );
            },
          )
        else
          _botonAccion(
            icono: Icons.check_circle_outline_rounded,
            titulo: 'Activar Usuario',
            descripcion: 'Este usuario podrá volver a iniciar sesión',
            color: const Color(0xFF10B981),
            onTap: () {
              _mostrarDialogoConfirmacion(
                titulo: 'Activar usuario',
                mensaje:
                    '¿Desea reactivar a ${widget.usuario.nombreCompleto}? Podrá iniciar sesión nuevamente.',
                botones: [
                  ('Cancelar', null),
                  ('Activar', () {
                    Navigator.pop(context);
                    widget.onHabilitar();
                    _mostrarSnack(
                      '${widget.usuario.nombreCompleto} fue activado',
                    );
                    Future.delayed(const Duration(milliseconds: 500), () {
                      Navigator.pop(context);
                    });
                  }),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _tarjetaInfo({
    required IconData icono,
    required String titulo,
    required String valor,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  valor,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonAccion({
    required IconData icono,
    required String titulo,
    required String descripcion,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descripcion,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: color.withOpacity(0.5),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarDialogoConfirmacion({
    required String titulo,
    required String mensaje,
    required List<(String, VoidCallback?)> botones,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          titulo,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        content: Text(
          mensaje,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        actions: botones
            .map(
              (btn) => TextButton(
                onPressed: btn.$2,
                child: Text(
                  btn.$1,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: btn.$2 != null
                        ? const Color(0xFFEF4444)
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
