import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/estadisticas_service.dart';

class EstadisticasRutasScreen extends StatefulWidget {
  const EstadisticasRutasScreen({super.key});

  @override
  State<EstadisticasRutasScreen> createState() => _EstadisticasRutasScreenState();
}

class _EstadisticasRutasScreenState extends State<EstadisticasRutasScreen> {
  final EstadisticasService _statsService = EstadisticasService();

  bool _cargando = true;
  String? _error;

  int _totalRutas = 0;
  int _rutasActivas = 0;
  int _rutasInactivas = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (data, error) = await _statsService.obtenerEstadisticasRutas();

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _error = error;
        _cargando = false;
      });
      return;
    }

    if (data != null) {
      setState(() {
        _totalRutas = data.totalRutas;
        _rutasActivas = data.rutasActivas;
        _rutasInactivas = data.rutasInactivas;
        _cargando = false;
      });
    } else {
      setState(() {
        _error = 'No se pudieron cargar los datos';
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Estadísticas de Rutas',
            style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withOpacity(0.6),
            onPressed: _cargando ? null : _cargarDatos,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF9333EA), strokeWidth: 2.5))
          : _error != null
              ? _buildError()
              : _buildBody(),
    );
  }

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded,
                  color: Colors.white.withOpacity(0.3), size: 56),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.6), fontSize: 15),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _cargarDatos,
                icon: const Icon(Icons.refresh_rounded),
                label: Text('Reintentar',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9333EA),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Resumen
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0EA5E9), Color(0xFF0284C7)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('📊 Resumen de Rutas',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(children: [
                  _statResumen('$_totalRutas', 'Total rutas', Colors.white),
                  const SizedBox(width: 16),
                  _statResumen('$_rutasActivas', 'Activas', const Color(0xFF4ADE80)),
                  const SizedBox(width: 16),
                  _statResumen('$_rutasInactivas', 'Inactivas', const Color(0xFFF59E0B)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Información sobre datos disponibles
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Row(children: [
              Icon(Icons.info_outline_rounded,
                  color: const Color(0xFF0EA5E9), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'El detalle de rutas individuales y su distribución por zona '
                  'está disponible en el backend pero requiere ampliar el modelo de datos.',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.5), fontSize: 12),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          Text('Resumen por indicador',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _tarjetaIndicador(
            icono: Icons.route_rounded,
            titulo: 'Total de rutas',
            valor: '$_totalRutas',
            color: const Color(0xFF9333EA),
            subtitulo: 'Rutas registradas en el sistema',
          ),
          const SizedBox(height: 10),
          _tarjetaIndicador(
            icono: Icons.check_circle_rounded,
            titulo: 'Rutas activas',
            valor: '$_rutasActivas',
            color: const Color(0xFF10B981),
            subtitulo: 'En operación actualmente',
          ),
          const SizedBox(height: 10),
          _tarjetaIndicador(
            icono: Icons.cancel_rounded,
            titulo: 'Rutas inactivas',
            valor: '$_rutasInactivas',
            color: const Color(0xFFF59E0B),
            subtitulo: 'Fuera de servicio',
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _tarjetaIndicador({
    required IconData icono,
    required String titulo,
    required String valor,
    required Color color,
    required String subtitulo,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 11)),
                const SizedBox(height: 2),
                Text(valor,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                Text(subtitulo,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.35),
                        fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statResumen(String valor, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(valor,
                style: GoogleFonts.poppins(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 10)),
          ],
        ),
      ),
    );
  }
}