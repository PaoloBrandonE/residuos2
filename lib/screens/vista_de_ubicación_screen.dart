import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'location_picker_screen.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA: ver (solo lectura) la ubicación de la vivienda registrada
// Si el usuario toca "Editar", navega al picker y devuelve la nueva
// ubicación seleccionada (o null si no cambió nada).
// ══════════════════════════════════════════════════════════════════
class LocationViewScreen extends StatelessWidget {
  final double latitud;
  final double longitud;
  final String? nombreUsuario;

  const LocationViewScreen({
    super.key,
    required this.latitud,
    required this.longitud,
    this.nombreUsuario,
  });

  @override
  Widget build(BuildContext context) {
    final ubicacion = LatLng(latitud, longitud);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        title: Text('Ubicación de vivienda',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: ubicacion,
              zoom: 16,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('ubicacion_vivienda'),
                position: ubicacion,
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueViolet,
                ),
              ),
            },
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            scrollGesturesEnabled: true,
            zoomGesturesEnabled: true,
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF12122A).withOpacity(0.95),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.home_rounded,
                      color: Color(0xFFB06EF5), size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      nombreUsuario != null
                          ? 'Vivienda de $nombreUsuario'
                          : 'Lat: ${latitud.toStringAsFixed(5)}  '
                          'Lng: ${longitud.toStringAsFixed(5)}',
                      style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final nuevaUbicacion = await Navigator.push<LatLng>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          LocationPickerScreen(ubicacionInicial: ubicacion),
                    ),
                  );
                  if (nuevaUbicacion != null && context.mounted) {
                    Navigator.pop(context, nuevaUbicacion);
                  }
                },
                icon: const Icon(Icons.edit_location_alt_rounded, size: 18),
                label: Text('Editar ubicación',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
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
}