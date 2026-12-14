import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import 'Nuevo_reporte_screen.dart';

typedef UserModel = PerfilUsuarioModel;

// ══════════════════════════════════════════════════════════════════
// MAPA — vista de zonas de recolección con estado y búsqueda
// Nota: esta vista no usa Google Maps SDK (requiere API key propia).
// Si más adelante agregas el paquete `google_maps_flutter`, puedes
// reemplazar el Container central por un GoogleMap real, usando
// las coordenadas de _zonas como marcadores.
// ══════════════════════════════════════════════════════════════════
class MapaScreen extends StatefulWidget {
  final UserModel usuario;
  const MapaScreen({super.key, required this.usuario});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _ZonaMapa {
  final String nombre;
  final String estado; // activo, pendiente, saturado
  final double lat;
  final double lng;
  final String ultimaRecoleccion;

  const _ZonaMapa({
    required this.nombre,
    required this.estado,
    required this.lat,
    required this.lng,
    required this.ultimaRecoleccion,
  });
}

class _MapaScreenState extends State<MapaScreen> {
  final _busquedaCtrl = TextEditingController();
  String _filtro = '';
  _ZonaMapa? _seleccionada;

  final List<_ZonaMapa> _zonas = const [
    _ZonaMapa(nombre: 'Zona A — Centro Histórico', estado: 'activo', lat: -13.5183, lng: -71.9781, ultimaRecoleccion: 'Hace 2 h'),
    _ZonaMapa(nombre: 'Zona B — San Blas', estado: 'pendiente', lat: -13.5150, lng: -71.9750, ultimaRecoleccion: 'Hace 8 h'),
    _ZonaMapa(nombre: 'Zona C — Mercado Central', estado: 'saturado', lat: -13.5220, lng: -71.9800, ultimaRecoleccion: 'Hace 14 h'),
    _ZonaMapa(nombre: 'Zona D — Wanchaq', estado: 'activo', lat: -13.5280, lng: -71.9650, ultimaRecoleccion: 'Hace 1 h'),
    _ZonaMapa(nombre: 'Zona E — Santiago', estado: 'pendiente', lat: -13.5300, lng: -71.9900, ultimaRecoleccion: 'Hace 6 h'),
  ];

  Color _colorEstado(String e) {
    switch (e) {
      case 'activo': return const Color(0xFF10B981);
      case 'saturado': return const Color(0xFFEF4444);
      default: return const Color(0xFFF59E0B);
    }
  }

  String _labelEstado(String e) {
    switch (e) {
      case 'activo': return 'En recolección';
      case 'saturado': return 'Saturado';
      default: return 'Pendiente';
    }
  }

  List<_ZonaMapa> get _zonasFiltradas => _filtro.isEmpty
      ? _zonas
      : _zonas.where((z) => z.nombre.toLowerCase().contains(_filtro.toLowerCase())).toList();

  Future<void> _reportarZona(_ZonaMapa z) async {
    final creado = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoReporteScreen(
          usuario: widget.usuario,
          latitude: z.lat,
          longitude: z.lng,
          address: z.nombre,
        ),
      ),
    );
    if (creado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ Reporte enviado para ${z.nombre}',
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
        backgroundColor: const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
    }
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Mapa de recolección',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: TextField(
                controller: _busquedaCtrl,
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                onChanged: (v) => setState(() => _filtro = v),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  icon: Icon(Icons.search_rounded, color: Colors.white.withOpacity(0.4), size: 20),
                  hintText: 'Buscar zona...',
                  hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.3), fontSize: 13),
                ),
              ),
            ),
          ),
          // "Lienzo" del mapa: representación esquemática por posición relativa
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF14142A),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _GridPainter()),
                  ),
                  ..._zonasFiltradas.map((z) {
                    // Posición relativa dentro del lienzo, a partir de lat/lng normalizados
                    final dx = ((z.lng + 71.99) * 900).clamp(20, 300).toDouble();
                    final dy = ((z.lat + 13.53) * -900).clamp(20, 180).toDouble();
                    final sel = _seleccionada == z;
                    return Positioned(
                      left: dx,
                      top: dy,
                      child: GestureDetector(
                        onTap: () => setState(() => _seleccionada = z),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.all(sel ? 8 : 6),
                          decoration: BoxDecoration(
                            color: _colorEstado(z.estado),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: sel ? 2 : 1),
                            boxShadow: [
                              BoxShadow(color: _colorEstado(z.estado).withOpacity(0.6), blurRadius: sel ? 12 : 6),
                            ],
                          ),
                          child: const Icon(Icons.delete_rounded, color: Colors.white, size: 12),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_seleccionada != null) _tarjetaDetalle(_seleccionada!),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: _zonasFiltradas.length,
              itemBuilder: (_, i) {
                final z = _zonasFiltradas[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _seleccionada = z),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(color: _colorEstado(z.estado), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(z.nombre, style: GoogleFonts.poppins(
                                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                              Text('${_labelEstado(z.estado)} · ${z.ultimaRecoleccion}',
                                  style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4), fontSize: 11)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.3), size: 18),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaDetalle(_ZonaMapa z) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _colorEstado(z.estado).withOpacity(0.1),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _colorEstado(z.estado).withOpacity(0.3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.location_on_rounded, color: _colorEstado(z.estado)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(z.nombre, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  Text('${_labelEstado(z.estado)} · última recolección: ${z.ultimaRecoleccion}',
                      style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 11)),
                  Text('Lat: ${z.lat.toStringAsFixed(4)}  Lng: ${z.lng.toStringAsFixed(4)}',
                      style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.35), fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _reportarZona(z),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _colorEstado(z.estado).withOpacity(0.5)),
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: Icon(Icons.report_problem_outlined, color: _colorEstado(z.estado), size: 16),
            label: Text('Reportar esta zona',
                style: GoogleFonts.poppins(
                    color: _colorEstado(z.estado), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    ),
  );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}