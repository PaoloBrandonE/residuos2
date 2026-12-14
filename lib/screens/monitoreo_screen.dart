import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/recolector_monitor_service.dart';

/// Monitoreo operativo: una "unidad" corresponde a un recolector y a la
/// última posición que él mismo registró en ubicaciones_recolector.
class MonitoreoScreen extends StatefulWidget {
  const MonitoreoScreen({super.key});

  @override
  State<MonitoreoScreen> createState() => _MonitoreoScreenState();
}

class _MonitoreoScreenState extends State<MonitoreoScreen> {
  final _service = RecolectorMonitorService();
  List<RecolectorMonitoreoModel> _recolectores = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() { _cargando = true; _error = null; });
    final (recolectores, error) = await _service.listar();
    if (!mounted) return;
    setState(() {
      _cargando = false;
      _error = error;
      _recolectores = recolectores ?? [];
    });
  }

  Future<void> _abrirMapa(RecolectorMonitoreoModel r) async {
    if (!r.tieneUbicacion) return;
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${r.latitud},${r.longitud}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el mapa.')));
    }
  }

  String _fecha(DateTime? fecha) {
    if (fecha == null) return 'Sin ubicación registrada';
    final local = fecha.toLocal();
    return 'Actualizado: ${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0D0D1A),
    appBar: AppBar(
      backgroundColor: Colors.white.withOpacity(.05), elevation: 0,
      title: Text('Monitoreo de recolectores', style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      actions: [IconButton(onPressed: _cargando ? null : _cargar, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: _cargando ? const Center(child: CircularProgressIndicator()) : _error != null ? _estadoError() : RefreshIndicator(
      onRefresh: _cargar,
      child: _recolectores.isEmpty ? ListView(children: [_vacio()]) : ListView(
        padding: const EdgeInsets.all(16), children: [
          Text('Se muestra la última ubicación reportada por cada recolector. El esquema actual no conserva historial de posiciones.', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 12),
          ..._recolectores.map(_tarjeta),
        ],
      ),
    ),
  );

  Widget _estadoError() => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.cloud_off_rounded, color: Colors.white38, size: 52), const SizedBox(height: 12),
    Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white70)), const SizedBox(height: 12),
    ElevatedButton(onPressed: _cargar, child: const Text('Reintentar')),
  ]));

  Widget _vacio() => Padding(padding: const EdgeInsets.only(top: 120), child: Center(child: Text('No hay recolectores registrados.', style: GoogleFonts.poppins(color: Colors.white54))));

  Widget _tarjeta(RecolectorMonitoreoModel r) {
    final color = r.tieneUbicacion ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    return Card(
      color: Colors.white.withOpacity(.05), margin: const EdgeInsets.only(bottom: 12),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(backgroundColor: color.withOpacity(.2), backgroundImage: r.avatarUrl == null ? null : NetworkImage(r.avatarUrl!), child: r.avatarUrl == null ? Icon(Icons.person_rounded, color: color) : null),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.nombre, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
            Text(r.email, style: GoogleFonts.poppins(color: Colors.white54, fontSize: 11)),
          ])),
          Chip(label: Text(r.tieneUbicacion ? 'En línea' : 'Sin ubicación'), backgroundColor: color.withOpacity(.15), labelStyle: GoogleFonts.poppins(color: color, fontSize: 10)),
        ]),
        const SizedBox(height: 12), Text(_fecha(r.actualizadaEn), style: GoogleFonts.poppins(color: Colors.white60, fontSize: 12)),
        if (r.tieneUbicacion) ...[
          const SizedBox(height: 4), Text('Lat ${r.latitud!.toStringAsFixed(6)} · Lng ${r.longitud!.toStringAsFixed(6)}', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 10), Align(alignment: Alignment.centerRight, child: OutlinedButton.icon(onPressed: () => _abrirMapa(r), icon: const Icon(Icons.map_rounded, size: 17), label: const Text('Ver ubicación'))),
        ],
      ])),
    );
  }
}
