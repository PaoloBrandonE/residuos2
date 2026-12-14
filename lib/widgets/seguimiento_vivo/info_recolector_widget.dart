import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/ubicacion_service.dart';

// ══════════════════════════════════════════════════════════════════
// WIDGET — Panel de Información del Recolector
//
// Muestra:
//   - Nombre del recolector
//   - Estado (En ruta / Sin conexión)
//   - Última actualización (formato relativo)
//   - Coordenadas actuales (lat, lng)
//
// Soporta el estado "sin ubicación" con mensaje informativo.
// ══════════════════════════════════════════════════════════════════

class InfoRecolectorWidget extends StatelessWidget {
  final String nombreRecolector;
  final UbicacionUnidad? ubicacion;
  final bool conexionActiva;

  const InfoRecolectorWidget({
    super.key,
    required this.nombreRecolector,
    this.ubicacion,
    this.conexionActiva = false,
  });

  Color get _colorEstado =>
      conexionActiva ? const Color(0xFF4ADE80) : const Color(0xFFEF4444);

  IconData get _iconoEstado =>
      conexionActiva ? Icons.local_shipping_rounded : Icons.sensors_off_rounded;

  String get _textoEstado => conexionActiva ? 'En ruta' : 'Sin conexión';

  String _hace(DateTime t) {
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 5) return 'hace un instante';
    if (s < 60) return 'hace ${s}s';
    if (s < 3600) return 'hace ${(s / 60).floor()} min';
    return 'hace ${(s / 3600).floor()} h';
  }

  @override
  Widget build(BuildContext context) {
    if (ubicacion == null) return _buildSinUbicacion();
    return _buildConUbicacion();
  }

  Widget _buildSinUbicacion() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_off_rounded,
              color: Color(0xFFF59E0B),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombreRecolector,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'El recolector aún no ha iniciado su recorrido.',
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildConUbicacion() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _colorEstado.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_iconoEstado, color: _colorEstado, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  nombreRecolector,
                  style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis, maxLines: 1,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _colorEstado.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _colorEstado.withOpacity(0.3)),
                ),
                child: Text(
                  _textoEstado,
                  style: GoogleFonts.poppins(
                    color: _colorEstado, fontSize: 11, fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _filaInfo(Icons.access_time_rounded,
              'Última actualización: ${_hace(ubicacion!.actualizadoEn)}'),
          const SizedBox(height: 6),
          _filaInfo(Icons.pin_drop_rounded,
              'Lat: ${ubicacion!.lat.toStringAsFixed(6)} · Lng: ${ubicacion!.lng.toStringAsFixed(6)}'),
        ],
      ),
    );
  }

  Widget _filaInfo(IconData icono, String texto) {
    return Row(
      children: [
        Icon(icono, color: Colors.white.withOpacity(0.4), size: 14),
        const SizedBox(width: 6),
        Text(texto,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.55), fontSize: 11,
            )),
      ],
    );
  }

  BoxDecoration _decoracionTarjeta() {
    return BoxDecoration(
      color: const Color(0xFF12122A).withOpacity(0.95),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(0.1)),
    );
  }
}

