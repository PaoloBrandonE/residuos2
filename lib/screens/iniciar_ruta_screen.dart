import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/ubicacion_service.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA: Iniciar Ruta (Recolector)
//
// Interfaz estilo "compartir ubicación en tiempo real" (WhatsApp):
//   - Google Map con la ubicación actual del recolector.
//   - Selector de intervalo de envío de ubicación (10s / 30s / 1 min).
//   - Botón INICIAR RUTA → "Compartiendo ubicación..." → DETENER.
//
// Cada intervalo seleccionado, se obtiene la posición GPS actual y se
// envía al backend vía UbicacionService.actualizarUbicacion() que usa
// POST /api/recolectores/ubicacion. El backend actualiza la tabla
// `ubicaciones_recolector` y ejecuta la lógica existente de geocercas
// y notificaciones FCM.
//
// El Timer se detiene al pulsar DETENER, al salir de la pantalla
// (dispose) y se evita la creación de múltiples Timers simultáneos.
// ══════════════════════════════════════════════════════════════════
class IniciarRutaScreen extends StatefulWidget {
  /// ID (uuid) del recolector autenticado.
  final String userId;

  const IniciarRutaScreen({super.key, required this.userId});

  @override
  State<IniciarRutaScreen> createState() => _IniciarRutaScreenState();
}

class _IniciarRutaScreenState extends State<IniciarRutaScreen> {
  final _ubicacionService = UbicacionService();

  GoogleMapController? _mapController;
  StreamSubscription<Position>? _posicionSub;
  Timer? _timerEnvio;

  // ── Estado de la pantalla ──────────────────────────────────────
  bool _iniciando = false;
  bool _rutaIniciada = false;
  bool _enviando = false;
  String? _error;

  // ── Ubicación actual ───────────────────────────────────────────
  LatLng? _miPosicion;

  // ── Intervalo seleccionado para el Timer de envío ──────────────
  Duration _intervaloSeleccionado = const Duration(seconds: 10);

  static const LatLng _cuscoCentro = LatLng(-13.5320, -71.9675);

  /// Opciones del selector de intervalo.
  static const List<Map<String, Object>> _opcionesIntervalo = [
    {'label': '10 segundos', 'valor': Duration(seconds: 10)},
    {'label': '30 segundos', 'valor': Duration(seconds: 30)},
    {'label': '1 minuto', 'valor': Duration(minutes: 1)},
  ];

  @override
  void dispose() {
    _detenerTimerEnvio();
    _posicionSub?.cancel();
    _posicionSub = null;
    _mapController?.dispose();
    super.dispose();
  }

  // ── Timer de envío ─────────────────────────────────────────────
  /// Cancela cualquier Timer activo. Evita múltiples Timers a la vez.
  void _detenerTimerEnvio() {
    _timerEnvio?.cancel();
    _timerEnvio = null;
  }

  /// Inicia el Timer periódico que envía la ubicación cada intervalo.
  void _iniciarTimerEnvio() {
    _detenerTimerEnvio(); // Evita múltiples Timers simultáneos.
    _timerEnvio = Timer.periodic(_intervaloSeleccionado, (_) {
      _enviarUbicacion();
    });
  }

  /// Obtiene la posición GPS actual y la envía al backend.
  /// Maneja errores de GPS, permisos y pérdida de conexión.
  Future<void> _enviarUbicacion() async {
    // Evita envíos concurrentes (por si una petición tarda más que el intervalo).
    if (_enviando) return;
    _enviando = true;

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );

      if (!mounted) return;

      final error = await _ubicacionService.actualizarUbicacion(
        userId: widget.userId,
        lat: pos.latitude,
        lng: pos.longitude,
      );

      if (!mounted) return;

      if (error == null) {
        final latLng = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _miPosicion = latLng;
          _error = null;
        });
        _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
      } else {
        setState(() => _error = error);
      }
    } on LocationServiceDisabledException {
      if (mounted) {
        setState(() => _error = 'GPS desactivado. Actívalo para continuar compartiendo.');
      }
    } on PermissionDeniedException {
      if (mounted) {
        setState(() => _error = 'Permiso de ubicación denegado.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'No se pudo enviar la ubicación: $e');
      }
    } finally {
      _enviando = false;
    }
  }

  Future<bool> _verificarPermisos() async {
    final servicioActivo = await Geolocator.isLocationServiceEnabled();
    if (!servicioActivo) {
      setState(() =>
          _error = 'Activa el GPS de tu dispositivo para iniciar la ruta');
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

  Future<void> _iniciarRuta() async {
    setState(() {
      _iniciando = true;
      _error = null;
    });

    final ok = await _verificarPermisos();
    if (!ok) {
      if (mounted) setState(() => _iniciando = false);
      return;
    }

    // Obtener la posición inicial una sola vez
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      );
      if (!mounted) return;
      final latLng = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _miPosicion = latLng;
        _iniciando = false;
        _rutaIniciada = true;
      });
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 17));

      // Envío inmediato al iniciar
      await _enviarUbicacion();

      // Iniciar Timer periódico con el intervalo seleccionado
      if (mounted && _rutaIniciada) {
        _iniciarTimerEnvio();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _iniciando = false;
          _error = 'No se pudo obtener tu ubicación: $e';
        });
      }
      return;
    }

    // ── Escuchar cambios de posición para mover el marcador ──────
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );
    _posicionSub =
        Geolocator.getPositionStream(locationSettings: settings).listen(
              (pos) => _onNuevaPosicion(pos),
          onError: (e) => setState(() => _error = 'Error de GPS: $e'),
        );
  }

  void _onNuevaPosicion(Position pos) {
    if (!mounted) return;
    final nueva = LatLng(pos.latitude, pos.longitude);
    setState(() {
      _miPosicion = nueva;
    });
    _mapController?.animateCamera(CameraUpdate.newLatLng(nueva));
  }

  Future<void> _detenerRuta() async {
    _detenerTimerEnvio();
    await _posicionSub?.cancel();
    _posicionSub = null;
    if (mounted) {
      setState(() {
        _rutaIniciada = false;
        _error = null;
      });
    }
  }

  String get _textoEstado {
    if (_iniciando) return 'Iniciando ruta...';
    if (_rutaIniciada) return 'Compartiendo ubicación...';
    return 'No estás compartiendo tu ubicación';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        title: Text('Iniciar ruta',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700)),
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
                          BitmapDescriptor.hueGreen),
                    ),
                  },
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),

          // ── Tarjeta superior: estado + selector de intervalo ────
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                _tarjetaEstado(),
                const SizedBox(height: 10),
                _selectorIntervalo(),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  _tarjetaError(_error!),
                ],
              ],
            ),
          ),

          // ── Botón grande INICIAR RUTA / DETENER ─────────────────
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _iniciando
                    ? null
                    : (_rutaIniciada ? _detenerRuta : _iniciarRuta),
                icon: _iniciando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(
                        _rutaIniciada
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_fill_rounded,
                        size: 26),
                label: Text(
                  _iniciando
                      ? 'Iniciando...'
                      : (_rutaIniciada ? 'DETENER' : 'INICIAR RUTA'),
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 1),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _rutaIniciada
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tarjeta de estado ───────────────────────────────────────────
  Widget _tarjetaEstado() {
    final activo = _rutaIniciada || _iniciando;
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
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: activo
                  ? const Color(0xFF4ADE80)
                  : Colors.white.withOpacity(0.3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _textoEstado,
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.85), fontSize: 13),
            ),
          ),
          if (activo)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF4ADE80).withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _formatearIntervalo(_intervaloSeleccionado),
                style: GoogleFonts.poppins(
                    color: const Color(0xFF4ADE80),
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  // ── Selector de intervalo ───────────────────────────────────────
  Widget _selectorIntervalo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A).withOpacity(0.95),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined,
              color: Color(0xFF4ADE80), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Enviar ubicación cada:',
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.75), fontSize: 12)),
          ),
          DropdownButton<Duration>(
            value: _intervaloSeleccionado,
            dropdownColor: const Color(0xFF1A1A2E),
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600),
            underline: const SizedBox.shrink(),
            icon: const Icon(Icons.arrow_drop_down_rounded,
                color: Color(0xFF4ADE80)),
            items: _opcionesIntervalo
                .map((op) => DropdownMenuItem<Duration>(
                      value: op['valor'] as Duration,
                      child: Text(op['label'] as String),
                    ))
                .toList(),
            onChanged: _rutaIniciada || _iniciando
                ? null
                : (valor) {
                    if (valor == null) return;
                    setState(() => _intervaloSeleccionado = valor);
                  },
          ),
        ],
      ),
    );
  }

  // ── Tarjeta de error ───────────────────────────────────────────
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

  // ── Formatea el intervalo para mostrarlo en la tarjeta ─────────
  String _formatearIntervalo(Duration d) {
    if (d.inMinutes >= 1) return 'cada 1 min';
    if (d.inSeconds >= 30) return 'cada 30s';
    return 'cada 10s';
  }
}