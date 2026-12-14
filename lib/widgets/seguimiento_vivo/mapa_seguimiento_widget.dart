import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../services/ubicacion_service.dart';

// ══════════════════════════════════════════════════════════════════
// WIDGET — Mapa de Seguimiento en Vivo
//
// Muestra un Google Maps con:
//   - Un único marcador del camión de recolección.
//   - Polyline opcional con el recorrido acumulado en la sesión.
//   - Centrado automático solo en la primera ubicación recibida.
//   - Navegación libre del usuario después del primer centrado.
// ══════════════════════════════════════════════════════════════════

class MapaSeguimientoWidget extends StatefulWidget {
  /// Posición actual del recolector. `null` = sin ubicación aún.
  final UbicacionUnidad? ubicacion;

  /// Historial de posiciones recibidas durante la sesión.
  final List<UbicacionUnidad> historialPosiciones;

  /// Si es `true`, dibuja una Polyline con el recorrido realizado.
  final bool mostrarRecorrido;

  const MapaSeguimientoWidget({
    super.key,
    required this.ubicacion,
    this.historialPosiciones = const [],
    this.mostrarRecorrido = true,
  });

  @override
  State<MapaSeguimientoWidget> createState() => _MapaSeguimientoWidgetState();
}

class _MapaSeguimientoWidgetState extends State<MapaSeguimientoWidget> {
  GoogleMapController? _mapController;
  bool _primerCentrado = false;

  /// Centro por defecto: Cusco, Perú.
  static const LatLng _centroDefecto = LatLng(-13.5320, -71.9675);

  static const String _markerId = 'camion_recolector';
  static const String _polylineId = 'recorrido_recolector';

  @override
  void didUpdateWidget(MapaSeguimientoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Centrar automáticamente solo la primera vez que recibimos ubicación.
    if (!_primerCentrado &&
        widget.ubicacion != null &&
        _mapController != null) {
      _centrarMapa(widget.ubicacion!);
    }
  }

  void _centrarMapa(UbicacionUnidad u) {
    _primerCentrado = true;
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(u.lat, u.lng), 15),
    );
  }

  /// Permite volver a centrar manualmente (llamado desde el botón externo).
  void centrarEnRecolector() {
    if (widget.ubicacion != null && _mapController != null) {
      _primerCentrado = true;
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(widget.ubicacion!.lat, widget.ubicacion!.lng),
          15,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pos = widget.ubicacion != null
        ? LatLng(widget.ubicacion!.lat, widget.ubicacion!.lng)
        : _centroDefecto;

    final markers = <Marker>{};
    if (widget.ubicacion != null) {
      markers.add(
        Marker(
          markerId: const MarkerId(_markerId),
          position: pos,
          anchor: const Offset(0.5, 0.5),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(title: '🚛 Recolector'),
        ),
      );
    }

    final polylines = <Polyline>{};
    if (widget.mostrarRecorrido && widget.historialPosiciones.length >= 2) {
      final puntos = widget.historialPosiciones
          .map((u) => LatLng(u.lat, u.lng))
          .toList();

      polylines.add(
        Polyline(
          polylineId: const PolylineId(_polylineId),
          points: puntos,
          color: const Color(0xFF0EA5E9),
          width: 4,
          geodesic: true,
        ),
      );
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: const CameraPosition(
            target: _centroDefecto,
            zoom: 14,
          ),
          markers: markers,
          polylines: polylines,
          onMapCreated: (controller) {
            _mapController = controller;
            // Si ya tenemos ubicación, centrar de inmediato.
            if (!_primerCentrado && widget.ubicacion != null) {
              _centrarMapa(widget.ubicacion!);
            }
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
        ),
        // Botón para re-centrar en el recolector.
        Positioned(
          bottom: 24,
          right: 20,
          child: FloatingActionButton(
            heroTag: 'centrar_seguimiento',
            backgroundColor: const Color(0xFF0EA5E9),
            mini: true,
            onPressed: () => centrarEnRecolector(),
            child: const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }
}
