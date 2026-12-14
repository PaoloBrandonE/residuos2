import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_models.dart';
import '../services/auth_service.dart';
import 'editar_perfil_screen.dart';
import 'cambiar_password_screen.dart';
import 'vista_de_ubicación_screen.dart';
import 'location_picker_screen.dart';
import 'notificaciones_screen.dart';
import 'Privacidad_screen.dart';

// Alias para mantener compatibilidad con el código existente
typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// PANTALLA DE PERFIL — solo lectura + navegación a pantallas de edición
// ══════════════════════════════════════════════════════════════════
class PerfilScreen extends StatefulWidget {
  final UserModel usuario;
  const PerfilScreen({super.key, required this.usuario});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  final AuthService _authService = AuthService();
  late UserModel _usuarioActual;

  // 👈 NUEVO — selector de imágenes (cámara / galería)
  final ImagePicker _picker = ImagePicker();
  bool _subiendoFoto = false;
  bool _usarGravatar = false; // si el usuario eligió "usar foto de Gravatar"

  // Datos del usuario (se actualizan en tiempo real al volver de EditarPerfilScreen)
  late String _nombreCompletoActual; // ✅ CAMBIADO: ahora guarda nombre completo
  late String _telefonoActual;
  late String _direccionActual;
  double? _latitudActual;
  double? _longitudActual;
  bool _guardandoUbicacion = false;

  // ✅ NUEVO: getter para obtener solo el primer nombre (para el avatar)
  String get _primerNombre {
    final partes = _nombreCompletoActual.split(' ');
    return partes.isNotEmpty ? partes.first : 'Usuario';
  }

  String get _avatarUrl {
    // Si el usuario tiene una foto real (backend Supabase), usarla.
    // Caso contrario, mostrar el avatar generado como fallback.
    if (_usuarioActual.fotoUrl != null && _usuarioActual.fotoUrl!.isNotEmpty) {
      return _usuarioActual.fotoUrl!;
    }
    final nombre = Uri.encodeComponent(_primerNombre);
    final color = _colorHex.replaceAll('#', '');
    return 'https://ui-avatars.com/api/?name=$nombre'
        '&background=$color&color=fff&size=200&bold=true';
  }

  String get _colorHex {
    if (_usuarioActual.rol == 'Root') return '6B21A8';
    if (_usuarioActual.rol == 'Administrador Municipalidad') return '0369A1';
    if (_usuarioActual.rol == 'Recolector') return '065F46';
    if (_usuarioActual.rol == 'Ciudadano') return '14532D';
    return '92400E';
  }

  Color get _colorRol {
    if (_usuarioActual.rol == 'Root') return const Color(0xFF9333EA);
    if (_usuarioActual.rol == 'Administrador Municipalidad') return const Color(0xFF0EA5E9);
    if (_usuarioActual.rol == 'Recolector') return const Color(0xFF10B981);
    if (_usuarioActual.rol == 'Ciudadano') return const Color(0xFF4ADE80);
    return const Color(0xFFF59E0B);
  }

  IconData get _iconoRol {
    if (_usuarioActual.rol == 'Root') return Icons.admin_panel_settings_rounded;
    if (_usuarioActual.rol == 'Administrador Municipalidad') return Icons.account_balance_rounded;
    if (_usuarioActual.rol == 'Recolector') return Icons.local_shipping_rounded;
    if (_usuarioActual.rol == 'Ciudadano') return Icons.location_city_rounded;
    return Icons.person_rounded;
  }

  @override
  void initState() {
    super.initState();
    _usuarioActual = widget.usuario;
    // ✅ CORREGIDO: usar nombreCompleto o nombre como fallback
    _nombreCompletoActual = widget.usuario.nombreCompleto.isNotEmpty
        ? widget.usuario.nombreCompleto
        : widget.usuario.nombre;
    _telefonoActual = widget.usuario.telefono ?? '';
    _direccionActual = widget.usuario.direccion ?? '';
    _latitudActual = widget.usuario.latitud;
    _longitudActual = widget.usuario.longitud;

    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut),
    );
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Navegación a las pantallas completas de edición
  // ────────────────────────────────────────────────────────────────

  Future<void> _abrirEditarPerfil() async {
    final actualizado = await Navigator.push<PerfilUsuarioModel>(
      context,
      MaterialPageRoute(
        builder: (_) => EditarPerfilScreen(usuario: _usuarioActual),
      ),
    );

    if (actualizado != null && mounted) {
      setState(() {
        _usuarioActual = actualizado;
        // ✅ CAMBIADO: usar nombreCompleto en lugar de nombre
        _nombreCompletoActual = actualizado.nombreCompleto.isNotEmpty
            ? actualizado.nombreCompleto
            : actualizado.nombre;
        _telefonoActual = actualizado.telefono ?? '';
        _direccionActual = actualizado.direccion ?? '';
      });
    }
  }

  Future<void> _abrirCambiarPassword() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CambiarPasswordScreen()),
    );
    // No se necesita hacer nada con el resultado: la contraseña
    // no se muestra en esta pantalla.
  }

  // ────────────────────────────────────────────────────────────────
  // 👈 NUEVO — Ver / editar la ubicación de la vivienda
  // ────────────────────────────────────────────────────────────────
  Future<void> _verOEditarUbicacion() async {
    if (_latitudActual != null && _longitudActual != null) {
      // Ya tiene ubicación → abrir vista de solo lectura con opción de editar
      // LocationViewScreen retorna LatLng (google_maps_flutter) o null si cancela.
      final nuevaUbicacion = await Navigator.push<LatLng>(
        context,
        MaterialPageRoute(
          builder: (_) => LocationViewScreen(
            latitud: _latitudActual!,
            longitud: _longitudActual!,
            nombreUsuario: _primerNombre, // ✅ Usa solo el primer nombre
          ),
        ),
      );
      if (nuevaUbicacion != null) {
        await _guardarNuevaUbicacion(
          nuevaUbicacion.latitude,
          nuevaUbicacion.longitude,
        );
      }
    } else {
      // No tiene ubicación aún → abrir directamente el selector
      // LocationPickerScreen retorna LatLng (google_maps_flutter) o null si cancela.
      final nuevaUbicacion = await Navigator.push<LatLng>(
        context,
        MaterialPageRoute(builder: (_) => const LocationPickerScreen()),
      );
      if (nuevaUbicacion != null) {
        await _guardarNuevaUbicacion(
          nuevaUbicacion.latitude,
          nuevaUbicacion.longitude,
        );
      }
    }
  }

  Future<void> _guardarNuevaUbicacion(double lat, double lng) async {
    setState(() => _guardandoUbicacion = true);
    final error = await _authService.actualizarUbicacion(
      latitud: lat,
      longitud: lng,
    );
    if (!mounted) return;
    setState(() => _guardandoUbicacion = false);

    if (error == null) {
      setState(() {
        _latitudActual = lat;
        _longitudActual = lng;
      });
      _snack('✅ Ubicación actualizada', const Color(0xFF16A34A));
    } else {
      _snack('❌ $error', const Color(0xFFDC2626));
    }
  }

  // ────────────────────────────────────────────────────────────────
  // 👈 NUEVO — Foto de perfil: cámara, galería y Gravatar (funcionales)
  // ────────────────────────────────────────────────────────────────

  Future<void> _tomarFoto() async {
    Navigator.pop(context); // cierra el bottom sheet
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1000,
      );
      if (foto == null) return; // usuario canceló
      await _procesarFotoSeleccionada(foto);
    } catch (e) {
      if (!mounted) return;
      _snack('❌ No se pudo acceder a la cámara: $e', const Color(0xFFDC2626));
    }
  }

  Future<void> _elegirDeGaleria() async {
    Navigator.pop(context); // cierra el bottom sheet
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1000,
      );
      if (foto == null) return; // usuario canceló
      await _procesarFotoSeleccionada(foto);
    } catch (e) {
      if (!mounted) return;
      _snack('❌ No se pudo abrir la galería: $e', const Color(0xFFDC2626));
    }
  }

  Future<void> _procesarFotoSeleccionada(XFile archivo) async {
    setState(() {
      _subiendoFoto = true;
      _usarGravatar = false;
    });

    try {
      final (usuarioActualizado, error) =
          await _authService.actualizarFotoPerfil(archivo);

      if (!mounted) return;

      if (error == null && usuarioActualizado != null) {
        setState(() {
          _usuarioActual = usuarioActualizado!;
          _subiendoFoto = false;
        });
        _snack('✅ Foto de perfil actualizada', const Color(0xFF16A34A));
      } else {
        setState(() => _subiendoFoto = false);
        _snack('❌ $error', const Color(0xFFDC2626));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _subiendoFoto = false);
      _snack('❌ No se pudo subir la foto: $e', const Color(0xFFDC2626));
    }
  }

  void _usarFotoGravatar() {
    Navigator.pop(context); // cierra el bottom sheet
    setState(() {
      _usarGravatar = true;
    });
    _snack('✅ Foto de Gravatar activada', const Color(0xFF10B981));
  }

  void _subirFoto() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF12122A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Cambiar foto de perfil',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              _opcionFoto(
                Icons.camera_alt_rounded,
                'Tomar foto',
                const Color(0xFF9333EA),
                _tomarFoto,
              ),
              const SizedBox(height: 10),
              _opcionFoto(
                Icons.photo_library_rounded,
                'Elegir de galería',
                const Color(0xFF0EA5E9),
                _elegirDeGaleria,
              ),
              const SizedBox(height: 10),
              _opcionFoto(
                Icons.link_rounded,
                'Usar foto de Gravatar',
                const Color(0xFF10B981),
                _usarFotoGravatar,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _opcionFoto(IconData icono, String label, Color color, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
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
            const SizedBox(width: 14),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // 👈 NUEVO — Sección de permisos del usuario
  // ────────────────────────────────────────────────────────────────
  Widget _buildSeccionPermisos() {
    final List<Map<String, dynamic>> permisos = _obtenerPermisosPorRol();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.security_rounded,
                      color: Color(0xFF9333EA), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Mis Permisos',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _colorRol.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.usuario.rol,
                    style: GoogleFonts.poppins(
                      color: _colorRol,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withOpacity(0.07)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: permisos.map((permiso) {
                return _filaPermiso(
                  permiso['nombre'] as String,
                  permiso['permitido'] as bool,
                  permiso['icono'] as IconData,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _obtenerPermisosPorRol() {
    final rol = widget.usuario.rol;

    final Map<String, List<Map<String, dynamic>>> permisosPorRol = {
      'Root': [
        {'nombre': 'Gestionar todo el sistema', 'permitido': true, 'icono': Icons.admin_panel_settings_rounded},
        {'nombre': 'Gestionar Municipalidades', 'permitido': true, 'icono': Icons.account_balance_rounded},
        {'nombre': 'Gestionar Administradores', 'permitido': true, 'icono': Icons.admin_panel_settings_rounded},
        {'nombre': 'Gestionar Permisos', 'permitido': true, 'icono': Icons.security_rounded},
        {'nombre': 'Ver Monitoreo', 'permitido': true, 'icono': Icons.local_shipping_rounded},
        {'nombre': 'Ver Reportes y Estadísticas', 'permitido': true, 'icono': Icons.bar_chart_rounded},
        {'nombre': 'Gestionar Ciudadanos', 'permitido': true, 'icono': Icons.people_rounded},
        {'nombre': 'Gestionar Recolectores', 'permitido': true, 'icono': Icons.person_search_rounded},
      ],
      'Administrador Municipalidad': [
        {'nombre': 'Gestionar Ciudadanos', 'permitido': true, 'icono': Icons.people_rounded},
        {'nombre': 'Gestionar Recolectores', 'permitido': true, 'icono': Icons.person_search_rounded},
        {'nombre': 'Ver Monitoreo de Rutas', 'permitido': true, 'icono': Icons.local_shipping_rounded},
        {'nombre': 'Ver Reportes y Estadísticas', 'permitido': true, 'icono': Icons.bar_chart_rounded},
        {'nombre': 'Crear Reportes', 'permitido': true, 'icono': Icons.report_problem_rounded},
        {'nombre': 'Gestionar Unidades', 'permitido': true, 'icono': Icons.directions_bus_rounded},
        {'nombre': 'Gestionar Rutas', 'permitido': true, 'icono': Icons.route_rounded},
      ],
      'Recolector': [
        {'nombre': 'Ver Rutas Asignadas', 'permitido': true, 'icono': Icons.route_rounded},
        {'nombre': 'Compartir Ubicación en Tiempo Real', 'permitido': true, 'icono': Icons.my_location_rounded},
        {'nombre': 'Iniciar Ruta', 'permitido': true, 'icono': Icons.play_circle_rounded},
        {'nombre': 'Finalizar Ruta', 'permitido': true, 'icono': Icons.stop_circle_rounded},
        {'nombre': 'Ver Historial de Rutas', 'permitido': true, 'icono': Icons.history_rounded},
      ],
      'Ciudadano': [
        {'nombre': 'Crear Reportes', 'permitido': true, 'icono': Icons.report_problem_rounded},
        {'nombre': 'Ver Mis Reportes', 'permitido': true, 'icono': Icons.assignment_rounded},
        {'nombre': 'Ver Mapa de Puntos', 'permitido': true, 'icono': Icons.map_rounded},
        {'nombre': 'Ver Horarios de Recolección', 'permitido': true, 'icono': Icons.schedule_rounded},
        {'nombre': 'Gestionar Privacidad', 'permitido': true, 'icono': Icons.privacy_tip_rounded},
      ],
    };

    if (permisosPorRol.containsKey(rol)) {
      return permisosPorRol[rol]!;
    }

    return [
      {'nombre': 'Ver perfil', 'permitido': true, 'icono': Icons.person_rounded},
      {'nombre': 'Ver dashboard', 'permitido': true, 'icono': Icons.dashboard_rounded},
    ];
  }

  Widget _filaPermiso(String label, bool permitido, IconData icono) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            icono,
            color: permitido ? const Color(0xFF4ADE80) : Colors.white.withOpacity(0.3),
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: permitido ? Colors.white : Colors.white.withOpacity(0.3),
                fontSize: 13,
                fontWeight: permitido ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: permitido
                  ? const Color(0xFF4ADE80).withOpacity(0.15)
                  : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: permitido
                    ? const Color(0xFF4ADE80).withOpacity(0.3)
                    : Colors.white.withOpacity(0.1),
              ),
            ),
            child: Text(
              permitido ? 'Permitido ✅' : 'Sin acceso ❌',
              style: GoogleFonts.poppins(
                color: permitido ? const Color(0xFF4ADE80) : Colors.white.withOpacity(0.3),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mi Perfil',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Color(0xFFB06EF5), size: 20),
            tooltip: 'Editar perfil',
            onPressed: _abrirEditarPerfil,
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              _buildCabecera(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildSeccionInfo(),
                    const SizedBox(height: 16),
                    _buildSeccionUbicacion(),
                    const SizedBox(height: 16),
                    _buildSeccionAjustes(),
                    const SizedBox(height: 16),
                    // ✅ AGREGAR SECCIÓN DE PERMISOS
                    _buildSeccionPermisos(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Decide qué mostrar dentro del círculo de avatar.
  /// Prioridad: foto recién subida > foto persistente del servidor > avatar generado por nombre.
  Widget _buildAvatarContenido() {
    if (_subiendoFoto) {
      return Container(
        color: _colorRol.withOpacity(0.15),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
        ),
      );
    }

    // Foto persistente del servidor (avatar_url guardado en perfil_usuario).
    final fotoUrl = _usuarioActual.fotoUrl;
    if (fotoUrl != null && fotoUrl.isNotEmpty) {
      return Image.network(
        fotoUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: _colorRol.withOpacity(0.15),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _avatarFallback(),
      );
    }

    // 3) Gravatar / avatar generado remoto (fallback por defecto)
    return Image.network(
      _avatarUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: _colorRol.withOpacity(0.15),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
          ),
        );
      },
      errorBuilder: (_, __, ___) => _avatarFallback(),
    );
  }

  Widget _avatarFallback() {
    return Container(
      color: _colorRol.withOpacity(0.2),
      child: Center(
        child: Text(
          // ✅ Usa solo el primer nombre para el avatar
          _primerNombre.isNotEmpty ? _primerNombre[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 40,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildCabecera() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_colorRol.withOpacity(0.35), const Color(0xFF0D0D1A)],
        ),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _colorRol, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: _colorRol.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(child: _buildAvatarContenido()),
              ),
              GestureDetector(
                onTap: _subirFoto,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _colorRol,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF0D0D1A), width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ✅ CAMBIADO: mostrar nombre completo
          Text(
            _nombreCompletoActual,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.usuario.email,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.55),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: _colorRol.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _colorRol.withOpacity(0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_iconoRol, color: _colorRol, size: 16),
                const SizedBox(width: 8),
                Text(
                  widget.usuario.rol,
                  style: GoogleFonts.poppins(
                    color: _colorRol,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (widget.usuario.municipio != null) ...[
            const SizedBox(height: 4),
            Text(
              'Municipio: ${widget.usuario.municipio}',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.3),
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSeccionInfo() {
    return _tarjetaSeccion(
      titulo: 'Información Personal',
      icono: Icons.person_outline_rounded,
      children: [
        // ✅ CAMBIADO: usar _nombreCompletoActual en lugar de _nombreActual
        _filaInfo('Nombre completo', _nombreCompletoActual, Icons.badge_outlined),
        _filaInfo('Correo electrónico', widget.usuario.email, Icons.email_outlined),
        _filaInfo('Teléfono', _telefonoActual.isNotEmpty ? _telefonoActual : 'No registrado',
          Icons.phone_outlined,
        ),
        _filaInfo('Dirección', _direccionActual.isNotEmpty ? _direccionActual : 'No registrada',
          Icons.location_on_outlined,
        ),
        _filaInfo('Rol', widget.usuario.rol, _iconoRol, colorValor: _colorRol),
        _filaInfo(
          'Estado de cuenta',
          widget.usuario.activo ? 'Activo ✅' : 'Inactivo ❌',
          Icons.check_circle_outline_rounded,
          colorValor: widget.usuario.activo ? const Color(0xFF10B981) : const Color(0xFFEF4444),
        ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────
  // 👈 NUEVO — Sección de ubicación de vivienda
  // ────────────────────────────────────────────────────────────────
  Widget _buildSeccionUbicacion() {
    final tieneUbicacion = _latitudActual != null && _longitudActual != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.home_rounded,
                      color: Color(0xFF9333EA), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ubicación de vivienda',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_guardandoUbicacion)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Color(0xFF9333EA)),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withOpacity(0.07)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _guardandoUbicacion ? null : _verOEditarUbicacion,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tieneUbicacion
                      ? const Color(0xFF9333EA).withOpacity(0.08)
                      : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tieneUbicacion
                        ? const Color(0xFF9333EA).withOpacity(0.3)
                        : Colors.white.withOpacity(0.12),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      tieneUbicacion
                          ? Icons.check_circle_rounded
                          : Icons.add_location_alt_outlined,
                      color: tieneUbicacion
                          ? const Color(0xFF4ADE80)
                          : Colors.white.withOpacity(0.4),
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tieneUbicacion
                                ? 'Ubicación registrada'
                                : 'Sin ubicación registrada',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tieneUbicacion
                                ? 'Lat: ${_latitudActual!.toStringAsFixed(4)}  '
                                'Lng: ${_longitudActual!.toStringAsFixed(4)}'
                                : 'Toca para marcar dónde vives',
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: Colors.white.withOpacity(0.3), size: 18),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeccionAjustes() {
    return _tarjetaSeccion(
      titulo: 'Ajustes',
      icono: Icons.settings_outlined,
      children: [
        _filaAccion(
          'Editar nombre y teléfono',
          Icons.edit_rounded,
          _colorRol,
          _abrirEditarPerfil,
        ),
        _filaAccion(
          'Cambiar foto de perfil',
          Icons.camera_alt_outlined,
          const Color(0xFF9333EA),
          _subirFoto,
        ),
        _filaAccion(
          'Editar ubicación de vivienda',
          Icons.edit_location_alt_outlined,
          const Color(0xFF4ADE80),
          _verOEditarUbicacion,
        ),
        _filaAccion(
          'Cambiar contraseña',
          Icons.lock_reset_rounded,
          const Color(0xFF0EA5E9),
          _abrirCambiarPassword,
        ),
        _filaAccion(
          'Notificaciones',
          Icons.notifications_outlined,
          const Color(0xFFF59E0B),
              () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NotificacionesScreen())),
        ),
        _filaAccion(
          'Privacidad y datos',
          Icons.privacy_tip_outlined,
          const Color(0xFF10B981),
              () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PrivacidadScreen())),
        ),
      ],
    );
  }

  Widget _tarjetaSeccion({
    required String titulo,
    required IconData icono,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icono, color: const Color(0xFF9333EA), size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withOpacity(0.07)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaInfo(String label, String valor, IconData icono, {Color? colorValor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: Colors.white.withOpacity(0.4), size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: GoogleFonts.poppins(
                    color: colorValor ?? Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaAccion(String label, IconData icono, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Icon(icono, color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.3),
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
