import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/ubicacion_service.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA DEL CONDUCTOR — comparte su ubicación GPS en tiempo real
// Envía posición a POST /api/recolectores/ubicacion (backend).
//
// Requiere: el userId (uuid del usuario logueado) para que el backend
// lo asocie correctamente en la tabla ubicaciones_recolector.
// ══════════════════════════════════════════════════════════════════
class CompartirUbicacionScreen extends StatefulWidget {
  final String userId;
  final String nombreUnidad;

  const CompartirUbicacionScreen({
    super.key,
    required this.userId,
    required this.nombreUnidad,
  });

  @override
  State<CompartirUbicacionScreen> createState() =>
      _CompartirUbicacionScreenState();
}

class _CompartirUbicacionScreenState extends State<CompartirUbicacionScreen> {
  final _ubicacionService = UbicacionService();
  GoogleMapController? _mapController;
  StreamSubscription<Position>? _posicionSub;

  bool _compartiendo = false;
  bool _cargandoInicio = false;
  LatLng? _miPosicion;
  String? _error;
  DateTime? _ultimoEnvio;
  int _enviosExitosos = 0;

  // ── Filtro local ───────────────────────────────────────────────
  static const double _minDistanciaUiMts = 5.0;
  LatLng? _ultimaPosicionUi;

  static const LatLng _cuscoCentro = LatLng(-13.5320, -71.9675);

  @override
  void dispose() {
    _posicionSub?.cancel();
    _posicionSub = null;
    super.dispose();
  }

  Future<bool> _verificarPermisos() async {
    final servicioActivo = await Geolocator.isLocationServiceEnabled();
    if (!servicioActivo) {
      setState(() => _error = 'Activa el GPS de tu dispositivo');
      return false;
    }
    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied) {
        setState(() => _error = 'Permiso de ubicación denegado');
        return false;
      }
    }
    if (permiso == LocationPermission.deniedForever) {
      setState(() =>
      _error = 'Habilita el permiso de ubicación desde ajustes');
      return false;
    }
    return true;
  }

  Future<void> _iniciarCompartir() async {
    setState(() {
      _cargandoInicio = true;
      _error = null;
    });

    final ok = await _verificarPermisos();
    if (!ok) {
      setState(() => _cargandoInicio = false);
      return;
    }

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 15,
    );

    _posicionSub =
        Geolocator.getPositionStream(locationSettings: settings).listen(
              (pos) => _onNuevaPosicion(pos),
          onError: (e) => setState(() => _error = 'Error de GPS: $e'),
        );

    setState(() {
      _compartiendo = true;
      _cargandoInicio = false;
    });
  }

  Future<void> _onNuevaPosicion(Position pos) async {
    final nueva = LatLng(pos.latitude, pos.longitude);

    // ── Filtro local de UI ───────────────────────────────────────
    final moverMapa = _ultimaPosicionUi == null ||
        _calcularDistancia(_ultimaPosicionUi!, nueva) >= _minDistanciaUiMts;
    if (moverMapa && mounted) {
      _ultimaPosicionUi = nueva;
      setState(() => _miPosicion = nueva);
      _mapController?.animateCamera(CameraUpdate.newLatLng(nueva));
    }

    // ── Enviar al backend vía servicio (con throttling interno) ──
    final error = await _ubicacionService.actualizarUbicacion(
      userId: widget.userId,
      lat: pos.latitude,
      lng: pos.longitude,
    );

    if (!mounted) return;

    if (error == null) {
      setState(() {
        _ultimoEnvio = DateTime.now();
        _enviosExitosos++;
        if (_error != null) _error = null;
      });
    } else {
      setState(() => _error = error);
    }
  }

  /// Distancia Haversine aproximada.
  double _calcularDistancia(LatLng a, LatLng b) {
    const int R = 6371000;
    final dLat = (b.latitude - a.latitude) * (math.pi / 180);
    final dLng = (b.longitude - a.longitude) * (math.pi / 180);
    final sin1 = math.sin(dLat / 2);
    final sin2 = math.sin(dLng / 2);
    final aVal = sin1 * sin1 +
        math.cos(a.latitude * math.pi / 180) *
            math.cos(b.latitude * math.pi / 180) *
            sin2 * sin2;
    return R * 2 * math.asin(math.sqrt(aVal));
  }

  Future<void> _detenerCompartir() async {
    await _posicionSub?.cancel();
    _posicionSub = null;
    if (mounted) setState(() => _compartiendo = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        title: Text('Compartir ubicación — ${widget.nombreUnidad}',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _cuscoCentro,
              zoom: 14,
            ),
            onMapCreated: (c) => _mapController = c,
            markers: _miPosicion == null
                ? {}
                : {
              Marker(
                markerId: const MarkerId('mi_posicion'),
                position: _miPosicion!,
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
            child: Column(
              children: [
                _tarjetaEstado(),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  _tarjetaError(_error!),
                ],
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _cargandoInicio
                    ? null
                    : (_compartiendo
                    ? () => _detenerCompartir()
                    : _iniciarCompartir),
                icon: _cargandoInicio
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : Icon(
                    _compartiendo
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_fill_rounded,
                    size: 22),
                label: Text(
                  _compartiendo
                      ? 'Detener compartir ubicación'
                      : 'Iniciar compartir ubicación',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  _compartiendo ? const Color(0xFFDC2626) : const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaEstado() {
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
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _compartiendo
                  ? const Color(0xFF4ADE80)
                  : Colors.white.withOpacity(0.3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _compartiendo
                  ? (_ultimoEnvio != null
                  ? 'Compartiendo · última señal ${_hace(_ultimoEnvio!)}'
                  : 'Compartiendo · esperando señal GPS...')
                  : 'No estás compartiendo tu ubicación',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.85), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaError(String msg) {
    return Container(
      padding: const EdgeInsets.all(12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFDC2626).withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDC2626).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Color(0xFFEF4444), size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(msg,
                style: GoogleFonts.poppins(
                    color: const Color(0xFFFCA5A5), fontSize: 12)),
          ),
        ],
      ),
    );
  }

  String _hace(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 5) return 'hace un instante';
    if (s < 60) return 'hace ${s}s';
    return 'hace ${(s / 60).floor()} min';
  }
}