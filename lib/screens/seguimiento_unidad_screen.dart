import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/unidad_service.dart';       // UnidadModel
import '../services/ubicacion_service.dart';     // UbicacionUnidad, tiempo real

// ══════════════════════════════════════════════════════════════════
// PANTALLA — Seguimiento en tiempo real de un recolector (ESPECTADOR)
// La posición viene de Supabase Realtime → ubicaciones_recolector,
// actualizada por el conductor vía POST /api/recolectores/ubicacion.
// ══════════════════════════════════════════════════════════════════
class SeguimientoUnidadScreen extends StatefulWidget {
  final UnidadModel unidad;
  const SeguimientoUnidadScreen({super.key, required this.unidad});

  @override
  State<SeguimientoUnidadScreen> createState() =>
      _SeguimientoUnidadScreenState();
}

class _SeguimientoUnidadScreenState extends State<SeguimientoUnidadScreen> {
  final _ubicacionService = UbicacionService();
  GoogleMapController? _mapController;

  UbicacionUnidad? _ubicacion;
  bool _cargandoInicial = true;
  bool _centradoAutomatico = true;

  // UUID del usuario asociado a esta unidad (viene de ultimaUbicacion)
  String? get _userId {
    final u = widget.unidad.ultimaUbicacion;
    if (u == null) return null;
    return (u['user_id'] ?? '').toString();
  }

  static const LatLng _cuscoCentro = LatLng(-13.5320, -71.9675);

  @override
  void initState() {
    super.initState();
    _cargarInicial();
    _suscribirse();
  }

  Future<void> _cargarInicial() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) {
      if (mounted) setState(() => _cargandoInicial = false);
      return;
    }

    final actual = await _ubicacionService.obtenerUbicacionActual(userId);
    if (!mounted) return;
    setState(() {
      _ubicacion = actual;
      _cargandoInicial = false;
    });
    if (actual != null) _moverCamara(LatLng(actual.lat, actual.lng));
  }

  void _suscribirse() {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;

    _ubicacionService.escucharUbicacion(
      userId: userId,
      onCambio: (nueva) {
        if (!mounted) return;
        setState(() => _ubicacion = nueva);
        if (_centradoAutomatico) {
          _moverCamara(LatLng(nueva.lat, nueva.lng));
        }
      },
    );
  }

  void _moverCamara(LatLng destino) {
    _mapController?.animateCamera(CameraUpdate.newLatLng(destino));
  }

  @override
  void dispose() {
    _ubicacionService.detenerEscucha();
    super.dispose();
  }

  Color get _color {
    final hex = widget.unidad.colorHex?.replaceFirst('#', '');
    if (hex == null || hex.length != 6) return const Color(0xFF9333EA);
    return Color(int.parse('FF$hex', radix: 16));
  }

  /// Una ubicación se considera "en vivo" si se actualizó hace menos de 3 min.
  bool get _enVivo =>
      _ubicacion != null &&
          DateTime.now().difference(_ubicacion!.actualizadoEn).inMinutes < 3;

  @override
  Widget build(BuildContext context) {
    final pos = _ubicacion == null
        ? _cuscoCentro
        : LatLng(_ubicacion!.lat, _ubicacion!.lng);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(widget.unidad.nombreDisplay,
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
      ),
      body: _cargandoInicial
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF9333EA), strokeWidth: 2.5))
          : Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: pos, zoom: 15),
            onMapCreated: (c) => _mapController = c,
            onCameraMoveStarted: () =>
                setState(() => _centradoAutomatico = false),
            markers: _ubicacion == null
                ? {}
                : {
              Marker(
                markerId: const MarkerId('unidad'),
                position: pos,
                anchor: const Offset(0.5, 0.5),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueViolet),
              ),
            },
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: _tarjetaEstado(),
          ),
          if (!_centradoAutomatico)
            Positioned(
              bottom: 24,
              right: 20,
              child: FloatingActionButton(
                backgroundColor: const Color(0xFF7C3AED),
                onPressed: () {
                  setState(() => _centradoAutomatico = true);
                  if (_ubicacion != null) {
                    _moverCamara(LatLng(_ubicacion!.lat, _ubicacion!.lng));
                  }
                },
                child: const Icon(Icons.my_location_rounded,
                    color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tarjetaEstado() {
    if (_ubicacion == null) {
      return _tarjeta(
        icono: Icons.location_off_rounded,
        color: const Color(0xFFF59E0B),
        titulo: 'Sin ubicación aún',
        subtitulo: 'Este recolector no ha compartido su posición.',
      );
    }

    return _tarjeta(
      icono: _enVivo ? Icons.sensors_rounded : Icons.sensors_off_rounded,
      color: _enVivo ? const Color(0xFF4ADE80) : Colors.white.withOpacity(0.4),
      titulo: _enVivo ? 'En vivo' : 'Fuera de línea',
      subtitulo: 'Última señal ${_hace(_ubicacion!.actualizadoEn)}',
    );
  }

  Widget _tarjeta({
    required IconData icono,
    required Color color,
    required String titulo,
    required String subtitulo,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A).withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                Text(subtitulo,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.55), fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _hace(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 5) return 'hace un instante';
    if (s < 60) return 'hace ${s}s';
    if (s < 3600) return 'hace ${(s / 60).floor()} min';
    return 'hace ${(s / 3600).floor()} h';
  }
}