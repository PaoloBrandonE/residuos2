import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/seguimiento_vivo_service.dart';
import '../services/ubicacion_service.dart';
import '../services/recolector_monitor_service.dart';
import '../widgets/seguimiento_vivo/mapa_seguimiento_widget.dart';
import '../widgets/seguimiento_vivo/info_recolector_widget.dart';

class SeguimientoVivoScreen extends StatefulWidget {
  const SeguimientoVivoScreen({super.key});
  @override
  State<SeguimientoVivoScreen> createState() => _SeguimientoVivoScreenState();
}

class _SeguimientoVivoScreenState extends State<SeguimientoVivoScreen> {
  final SeguimientoVivoService _service = SeguimientoVivoService();

  List<RecolectorMonitoreoModel> _recolectores = [];
  bool _cargandoLista = true;
  String? _errorLista;

  RecolectorMonitoreoModel? _recolectorSeleccionado;
  UbicacionUnidad? _ubicacionActual;
  bool _conexionActiva = false;
  String? _errorSeguimiento;
  final List<UbicacionUnidad> _historial = [];

  StreamSubscription<EstadoSeguimiento>? _sub;

  @override
  void initState() {
    super.initState();
    _cargarRecolectores();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _service.dispose();
    super.dispose();
  }

  Future<void> _cargarRecolectores() async {
    setState(() { _cargandoLista = true; _errorLista = null; });
    final (recolectores, error) = await _service.listarRecolectores();
    if (!mounted) return;
    setState(() {
      _cargandoLista = false;
      if (error != null) { _errorLista = error; }
      else { _recolectores = recolectores ?? []; }
    });
  }

  void _seleccionarRecolector(RecolectorMonitoreoModel r) {
    _sub?.cancel();
    _historial.clear();
    setState(() {
      _recolectorSeleccionado = r;
      _ubicacionActual = null;
      _conexionActiva = false;
      _errorSeguimiento = null;
    });
    _service.iniciarSeguimiento(r.id);
    _sub = _service.estadoStream.listen((estado) {
      if (!mounted) return;
      setState(() {
        if (estado.error != null) { _errorSeguimiento = estado.error; return; }
        _errorSeguimiento = null;
        _ubicacionActual = estado.ubicacion;
        _conexionActiva = estado.conexionActiva;
        if (estado.ubicacion != null) { _historial.add(estado.ubicacion!); }
      });
    });
  }

  void _volverALista() {
    _sub?.cancel();
    _service.detenerSeguimiento();
    _historial.clear();
    setState(() {
      _recolectorSeleccionado = null;
      _ubicacionActual = null;
      _conexionActiva = false;
      _errorSeguimiento = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: _recolectorSeleccionado != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: _volverALista,
              )
            : null,
        title: Text(
          'Seguimiento en Vivo',
          style: GoogleFonts.poppins(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_recolectorSeleccionado == null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              color: Colors.white.withOpacity(0.5),
              onPressed: _cargandoLista ? null : _cargarRecolectores,
            ),
        ],
      ),
      body: _recolectorSeleccionado != null
          ? _buildSeguimiento()
          : _buildLista(),
    );
  }

  Widget _buildLista() {
    if (_cargandoLista) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF0EA5E9), strokeWidth: 2.5),
      );
    }
    if (_errorLista != null) {
      return _buildError(_errorLista!, onRetry: _cargarRecolectores);
    }
    if (_recolectores.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_off_rounded,
                color: Colors.white.withOpacity(0.3), size: 60),
            const SizedBox(height: 16),
            Text('No hay recolectores registrados.',
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: const Color(0xFF0EA5E9),
      onRefresh: _cargarRecolectores,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _recolectores.length,
        itemBuilder: (_, i) => _tarjetaRecolector(_recolectores[i]),
      ),
    );
  }

  Widget _tarjetaRecolector(RecolectorMonitoreoModel r) {
    final tieneUb = r.tieneUbicacion;
    final color = tieneUb ? const Color(0xFF0EA5E9) : const Color(0xFFF59E0B);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _seleccionarRecolector(r),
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
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(
                  tieneUb ? Icons.local_shipping_rounded : Icons.person_off_rounded,
                  color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.nombre,
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(r.email,
                      style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.4), fontSize: 11)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(tieneUb ? 'En línea' : 'Sin ubicación',
                  style: GoogleFonts.poppins(
                      color: color, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.3), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildSeguimiento() {
    final r = _recolectorSeleccionado!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: InfoRecolectorWidget(
            nombreRecolector: r.nombre,
            ubicacion: _ubicacionActual,
            conexionActiva: _conexionActiva,
          ),
        ),
        if (_errorSeguimiento != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off_rounded,
                      color: Color(0xFFEF4444), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_errorSeguimiento!,
                        style: GoogleFonts.poppins(
                            color: const Color(0xFFFCA5A5), fontSize: 11)),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MapaSeguimientoWidget(
                ubicacion: _ubicacionActual,
                historialPosiciones: _historial,
                mostrarRecorrido: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(String mensaje, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: Colors.white38, size: 52),
            const SizedBox(height: 12),
            Text(mensaje, textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0EA5E9),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


