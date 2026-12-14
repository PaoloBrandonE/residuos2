import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/unidad_service.dart';
import 'seguimiento_unidad_screen.dart';

// ══════════════════════════════════════════════════════════════════
// SEGUIMIENTO — lista de unidades de recolección con datos reales.
// Al tocar una unidad, navega a SeguimientoUnidadScreen para ver su
// mapa en vivo (posición vía UbicacionService / Supabase Realtime).
// ══════════════════════════════════════════════════════════════════
class SeguimientoScreen extends StatefulWidget {
  const SeguimientoScreen({super.key});

  @override
  State<SeguimientoScreen> createState() => _SeguimientoScreenState();
}

class _SeguimientoScreenState extends State<SeguimientoScreen> {
  final UnidadService _unidadService = UnidadService();

  List<UnidadModel> _unidades = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarUnidades();
  }

  Future<void> _cargarUnidades() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (unidades, error) = await _unidadService.listarUnidades();

    if (!mounted) return;
    setState(() {
      _cargando = false;
      if (error != null) {
        _error = error;
      } else {
        _unidades = unidades ?? [];
      }
    });
  }

  void _abrirDetalle(UnidadModel unidad) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SeguimientoUnidadScreen(unidad: unidad),
      ),
    );
  }

  Color _color(UnidadModel u) {
    if (!u.estado) return Colors.white.withOpacity(0.3); // unidad inactiva
    return u.tieneUbicacion ? const Color(0xFF0EA5E9) : const Color(0xFFF59E0B);
  }

  String _labelEstado(UnidadModel u) {
    if (!u.estado) return 'Inactiva';
    return u.tieneUbicacion ? 'En línea' : 'Sin ubicación';
  }

  IconData _iconoEstado(UnidadModel u) {
    if (!u.estado) return Icons.pause_circle_filled_rounded;
    return u.tieneUbicacion
        ? Icons.local_shipping_rounded
        : Icons.location_off_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Seguimiento de unidades',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
        actions: [
          if (_cargando)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(width: 16, height: 16,
                  child: CircularProgressIndicator(color: Color(0xFF9333EA), strokeWidth: 2)),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              color: Colors.white.withOpacity(0.5),
              onPressed: _cargarUnidades,
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF9333EA), strokeWidth: 2.5),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded, color: Colors.white.withOpacity(0.3), size: 60),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _cargarUnidades,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9333EA),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_unidades.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_shipping_outlined, color: Colors.white.withOpacity(0.3), size: 60),
            const SizedBox(height: 16),
            Text('No hay unidades registradas',
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.5), fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFF9333EA),
      onRefresh: _cargarUnidades,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _unidades.length,
        itemBuilder: (_, i) {
          final u = _unidades[i];
          final color = _color(u);
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _abrirDetalle(u),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_iconoEstado(u), color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.nombreDisplay,
                            style: GoogleFonts.poppins(
                                color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(
                          u.placa != null && u.placa!.isNotEmpty
                              ? '${u.codigo} · ${u.placa}'
                              : u.codigo,
                          style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_labelEstado(u),
                        style: GoogleFonts.poppins(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.3), size: 18),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}