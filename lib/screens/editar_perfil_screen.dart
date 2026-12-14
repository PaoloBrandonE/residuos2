import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/auth_service.dart';
import '../models/user_models.dart';
import 'location_picker_screen.dart';
import '../services/location_service.dart';

// ═══════════════════════════════════════════════════════════════════
// PANTALLA COMPLETA — EDITAR PERFIL
// ═══════════════════════════════════════════════════════════════════
class EditarPerfilScreen extends StatefulWidget {
  final PerfilUsuarioModel usuario;
  const EditarPerfilScreen({super.key, required this.usuario});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _authService = AuthService();

  late final TextEditingController _nombreCtrl;
  late final TextEditingController _primerApellidoCtrl;
  late final TextEditingController _segundoApellidoCtrl;
  late final TextEditingController _telefonoCtrl;
  late final TextEditingController _direccionCtrl;

  bool _guardando = false;

  final _locationService = LocationService();
  double? _lat;
  double? _lng;
  String? _distrito;
  String _direccionTexto = 'Toca para seleccionar tu ubicación';
  bool _cargandoDireccion = false;

  static const Color _fondo = Color(0xFF0D0D1A);
  static const Color _purpura = Color(0xFF9333EA);

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.usuario.nombre);
    _primerApellidoCtrl = TextEditingController(
        text: widget.usuario.primerApellido ?? ''
    );
    _segundoApellidoCtrl = TextEditingController(
        text: widget.usuario.segundoApellido ?? ''
    );
    _telefonoCtrl = TextEditingController(
        text: widget.usuario.telefono ?? ''
    );
    _direccionCtrl = TextEditingController(
        text: widget.usuario.direccion ?? ''
    );

    if (widget.usuario.direccion != null &&
        widget.usuario.direccion!.trim().isNotEmpty) {
      _direccionTexto = widget.usuario.direccion!;
    }

    if (widget.usuario.latitud != null && widget.usuario.longitud != null) {
      _lat = widget.usuario.latitud;
      _lng = widget.usuario.longitud;
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _primerApellidoCtrl.dispose();
    _segundoApellidoCtrl.dispose();
    _telefonoCtrl.dispose();
    _direccionCtrl.dispose();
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

  Future<void> _seleccionarUbicacion() async {
    final resultado = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          ubicacionInicial:
          (_lat != null && _lng != null) ? LatLng(_lat!, _lng!) : null,
        ),
      ),
    );

    if (resultado == null) return;

    setState(() {
      _lat = resultado.latitude;
      _lng = resultado.longitude;
      _cargandoDireccion = true;
      _direccionTexto = 'Buscando dirección...';
    });

    final direccion = await _locationService.getAddressFromLatLng(
      resultado.latitude,
      resultado.longitude,
    );
    final distrito = await _locationService.getDistritoFromLatLng(
      resultado.latitude,
      resultado.longitude,
    );

    if (!mounted) return;
    setState(() {
      _direccionTexto = direccion;
      _distrito = distrito;
      _cargandoDireccion = false;
    });
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    final primerApellido = _primerApellidoCtrl.text.trim();
    final segundoApellido = _segundoApellidoCtrl.text.trim();
    final telefono = _telefonoCtrl.text.trim();
    final direccion = _direccionCtrl.text.trim();

    if (nombre.isEmpty) {
      _snack('⚠️ El nombre no puede estar vacío', const Color(0xFFF59E0B));
      return;
    }
    if (nombre.length < 2) {
      _snack('⚠️ El nombre debe tener al menos 2 caracteres', const Color(0xFFF59E0B));
      return;
    }
    if (primerApellido.isEmpty) {
      _snack('⚠️ El primer apellido no puede estar vacío', const Color(0xFFF59E0B));
      return;
    }
    if (primerApellido.length < 2) {
      _snack('⚠️ El primer apellido debe tener al menos 2 caracteres', const Color(0xFFF59E0B));
      return;
    }
    if (segundoApellido.isEmpty) {
      _snack('⚠️ El segundo apellido no puede estar vacío', const Color(0xFFF59E0B));
      return;
    }
    if (segundoApellido.length < 2) {
      _snack('⚠️ El segundo apellido debe tener al menos 2 caracteres', const Color(0xFFF59E0B));
      return;
    }

    setState(() => _guardando = true);

    try {
      final (usuarioActualizado, error) = await _authService.actualizarPerfil(
        nombre: nombre,
        primerApellido: primerApellido,
        segundoApellido: segundoApellido,
        telefono: telefono.isNotEmpty ? telefono : null,
        direccion: direccion.isNotEmpty ? direccion : null,
      );

      if (!mounted) return;

      if (error != null) {
        setState(() => _guardando = false);
        _snack('❌ $error', const Color(0xFFEF4444));
        return;
      }

      if (usuarioActualizado != null) {
        _snack('✅ Perfil actualizado correctamente', const Color(0xFF10B981));
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        Navigator.pop(context, usuarioActualizado);
      } else {
        setState(() => _guardando = false);
        _snack('❌ No se recibió información del perfil', const Color(0xFFEF4444));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _snack('❌ Error: ${e.toString()}', const Color(0xFFEF4444));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Editar Perfil',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _guardando ? null : () => Navigator.pop(context),
            child: Text(
              'Cancelar',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Datos personales',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Actualiza tus datos personales.',
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 28),

              _campo('Nombre *', _nombreCtrl, Icons.person_outlined, TextInputType.name),
              const SizedBox(height: 16),
              _campo('Primer Apellido *', _primerApellidoCtrl, Icons.family_restroom_outlined, TextInputType.name),
              const SizedBox(height: 16),
              _campo('Segundo Apellido *', _segundoApellidoCtrl, Icons.family_restroom_outlined, TextInputType.name),
              const SizedBox(height: 16),
              _campo('Teléfono', _telefonoCtrl, Icons.phone_outlined, TextInputType.phone),
              const SizedBox(height: 16),
              _campo('Dirección', _direccionCtrl, Icons.location_on_outlined, TextInputType.streetAddress, maxLines: 2),
              const SizedBox(height: 16),

              _campoDireccionMapa(),
              if (_distrito != null) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'Distrito detectado: $_distrito',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.3),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),

              Text(
                'El correo electrónico no puede modificarse.',
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.3),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 36),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: _guardando
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.save_rounded, size: 20),
                  label: Text(
                    _guardando ? 'Guardando...' : 'Guardar cambios',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _purpura,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campo(
      String hint,
      TextEditingController ctrl,
      IconData icono,
      TextInputType tipo, {
        bool required = true,
        int maxLines = 1,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hint,
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.75),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          keyboardType: tipo,
          maxLines: maxLines,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.3),
              fontSize: 14,
            ),
            prefixIcon: Icon(
              icono,
              color: Colors.white.withOpacity(0.4),
              size: 20,
            ),
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _purpura),
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _campoDireccionMapa() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ubicación en el mapa',
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.75),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: _cargandoDireccion ? null : _seleccionarUbicacion,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _lat == null
                    ? Colors.white.withOpacity(0.1)
                    : _purpura.withOpacity(0.6),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: _lat == null
                      ? Colors.white.withOpacity(0.4)
                      : const Color(0xFFB06EF5),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _cargandoDireccion
                      ? Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFB06EF5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Buscando dirección...',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.3),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  )
                      : Text(
                    _direccionTexto,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}