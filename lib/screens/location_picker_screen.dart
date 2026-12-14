import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA: seleccionar / editar la ubicación de la vivienda
// Usa google_maps_flutter (ya incluido en el proyecto)
// ══════════════════════════════════════════════════════════════════
class LocationPickerScreen extends StatefulWidget {
  final LatLng? ubicacionInicial;
  const LocationPickerScreen({super.key, this.ubicacionInicial});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _mapController;
  late LatLng _ubicacion;
  bool _cargandoGps = false;

  // Centro por defecto: Plaza de Armas del Cusco
  static const LatLng _cuscoCentro = LatLng(-13.5320, -71.9675);

  @override
  void initState() {
    super.initState();
    _ubicacion = widget.ubicacionInicial ?? _cuscoCentro;

    // Si no vino una ubicación inicial (registro nuevo), intentamos
    // centrar automáticamente en el GPS del usuario al abrir el mapa.
    if (widget.ubicacionInicial == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _usarMiUbicacion());
    }
  }

  Future<void> _usarMiUbicacion() async {
    setState(() => _cargandoGps = true);
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo) {
        _mostrarError('Activa el GPS de tu dispositivo');
        return;
      }
      LocationPermission permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
        if (permiso == LocationPermission.denied) {
          _mostrarError('Permiso de ubicación denegado');
          return;
        }
      }
      if (permiso == LocationPermission.deniedForever) {
        _mostrarError('Habilita el permiso de ubicación desde ajustes');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final nueva = LatLng(pos.latitude, pos.longitude);
      setState(() => _ubicacion = nueva);
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(nueva, 16));
    } catch (_) {
      _mostrarError('No se pudo obtener tu ubicación');
    } finally {
      if (mounted) setState(() => _cargandoGps = false);
    }
  }

  void _mostrarError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(color: Colors.white)),
      backgroundColor: const Color(0xFFDC2626),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        title: Text('Marca tu vivienda',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _ubicacion,
              zoom: 15,
            ),
            onMapCreated: (controller) => _mapController = controller,
            onTap: (point) => setState(() => _ubicacion = point),
            markers: {
              Marker(
                markerId: const MarkerId('ubicacion_vivienda'),
                position: _ubicacion,
                draggable: true,
                onDragEnd: (point) => setState(() => _ubicacion = point),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueViolet,
                ),
              ),
            },
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          if (_cargandoGps)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF12122A).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFB06EF5)),
                    ),
                    const SizedBox(width: 10),
                    Text('Buscando tu ubicación...',
                        style: GoogleFonts.poppins(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ),
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12122A).withOpacity(0.95),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: Color(0xFFB06EF5), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Lat: ${_ubicacion.latitude.toStringAsFixed(5)}  '
                              'Lng: ${_ubicacion.longitude.toStringAsFixed(5)}',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _cargandoGps ? null : _usarMiUbicacion,
                        icon: _cargandoGps
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                            : const Icon(Icons.my_location_rounded,
                            color: Colors.white, size: 18),
                        label: Text('Mi ubicación',
                            style: GoogleFonts.poppins(color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side:
                          BorderSide(color: Colors.white.withOpacity(0.3)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context, _ubicacion),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text('Confirmar',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}