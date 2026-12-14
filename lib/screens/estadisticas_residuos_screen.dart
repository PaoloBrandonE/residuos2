import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import '../services/estadisticas_service.dart';

// ══════════════════════════════════════════════════════════════════
// ESTADÍSTICAS DE RESIDUOS — datos reales desde backend
// ══════════════════════════════════════════════════════════════════
class EstadisticasResiduosScreen extends StatefulWidget {
  const EstadisticasResiduosScreen({super.key});
  @override
  State<EstadisticasResiduosScreen> createState() =>
      _EstadisticasResiduosScreenState();
}

class _EstadisticasResiduosScreenState
    extends State<EstadisticasResiduosScreen>
    with SingleTickerProviderStateMixin {
  final EstadisticasService _statsService = EstadisticasService();

  late AnimationController _ctrl;
  late Animation<double> _anim;

  bool _cargando = true;
  String? _error;

  double _totalKg = 0;
  int _totalRecolecciones = 0;
  double _totalKgTon = 0;
  List<_Dato> _porTipo = [];
  List<_Dato> _porMes = [];

  Map<String, int> _reportesPorEstado = {};

  static const _coloresTipo = [
    Color(0xFF10B981),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFF9333EA),
    Color(0xFF4ADE80),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1300));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _cargarDatos();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (data, error) = await _statsService.obtenerEstadisticasResiduos(
      desde: DateTime(DateTime.now().year, DateTime.now().month, 1),
      hasta: DateTime.now(),
    );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _error = error;
        _cargando = false;
      });
      return;
    }

    if (data != null) {
      // Mapear por tipo de residuo
      final porTipo = <_Dato>[];
      var idx = 0;
      data.residuosPorTipo.forEach((tipo, kg) {
        porTipo.add(_Dato(tipo, kg, _coloresTipo[idx % _coloresTipo.length]));
        idx++;
      });
      // Ordenar por cantidad descendente
      porTipo.sort((a, b) => b.valor.compareTo(a.valor));

      setState(() {
        _totalKg = data.totalKg;
        _totalKgTon = data.totalKg / 1000;
        _totalRecolecciones = (data.residuosPorTipo.values.fold(0, (s, v) => s + v));
        _porTipo = porTipo;
        _cargando = false;
      });
    } else {
      setState(() {
        _error = 'No se pudieron cargar los datos';
        _cargando = false;
      });
    }

    _ctrl.forward(from: 0);
  }

  int get _totalKilos {
    int total = 0;
    for (final d in _porTipo) {
      total += d.valor;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Estadísticas · Residuos',
            style: GoogleFonts.poppins(fontSize: 16,
                fontWeight: FontWeight.w700, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withOpacity(0.6),
            tooltip: 'Actualizar',
            onPressed: _cargando ? null : _cargarDatos,
          ),
        ],
      ),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF9333EA), strokeWidth: 2.5))
          : _error != null
              ? _buildError()
              : AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                _kpi('${_totalKgTon.toStringAsFixed(1)}T', 'Total mes',
                    const Color(0xFF10B981),
                    Icons.delete_outline_rounded),
                const SizedBox(width: 10),
                _kpi('$_totalRecolecciones kg', 'Recolectados',
                    const Color(0xFF0EA5E9),
                    Icons.today_rounded),
                const SizedBox(width: 10),
                _kpi('$_totalKilos kg', 'En el período',
                    const Color(0xFF4ADE80),
                    Icons.bar_chart_rounded),
              ]),
              const SizedBox(height: 24),
              _titulo('Composición de Residuos'),
              const SizedBox(height: 14),
              _tarjeta(child: Column(children: [
                SizedBox(
                  height: 220,
                  child: _porTipo.isEmpty
                      ? Center(child: Text('Sin datos de residuos',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.4))))
                      : CustomPaint(
                    painter: _PintorTorta3D(
                        datos: _porTipo, progreso: _anim.value),
                    child: Center(child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$_totalKilos',
                            style: GoogleFonts.poppins(color: Colors.white,
                                fontSize: 26, fontWeight: FontWeight.w800)),
                        Text('kg total', style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 11)),
                      ],
                    )),
                  ),
                ),
                const SizedBox(height: 16),
                ..._porTipo.map((d) {
                  final total = _totalKilos > 0 ? d.valor / _totalKilos : 0.0;
                  final pct = _totalKilos > 0
                      ? (d.valor / _totalKilos * 100).toStringAsFixed(1)
                      : '0';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Container(width: 12, height: 12,
                          decoration: BoxDecoration(
                              color: d.color,
                              borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(d.etiqueta,
                          style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 13))),
                      Text('${d.valor} kg',
                          style: GoogleFonts.poppins(color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 60,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: total * _anim.value,
                            backgroundColor:
                            Colors.white.withOpacity(0.08),
                            valueColor:
                            AlwaysStoppedAnimation<Color>(d.color),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('$pct%', style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 10)),
                    ]),
                  );
                }),
              ])),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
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

  Widget _titulo(String t) => Text(t, style: GoogleFonts.poppins(
      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700));

  Widget _tarjeta({required Widget child}) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: child);

  Widget _kpi(String v, String l, Color c, IconData i) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withOpacity(0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(i, color: c, size: 20),
            const SizedBox(height: 6),
            Text(v, style: GoogleFonts.poppins(color: Colors.white,
                fontSize: 16, fontWeight: FontWeight.w800)),
            Text(l, style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.45), fontSize: 10)),
          ]),
    ),
  );
}

class _Dato {
  final String etiqueta;
  final int valor;
  final Color color;
  const _Dato(this.etiqueta, this.valor, this.color);
}

class _PintorTorta3D extends CustomPainter {
  final List<_Dato> datos;
  final double progreso;
  _PintorTorta3D({required this.datos, required this.progreso});

  @override
  void paint(Canvas canvas, Size size) {
    final total = datos.fold(0, (s, d) => s + d.valor).toDouble();
    if (total == 0) return;
    final centro = Offset(size.width / 2, size.height / 2);
    final radio = math.min(size.width, size.height) / 2 - 12;
    var inicio = -math.pi / 2;

    for (final d in datos) {
      final barrido = (d.valor / total) * 2 * math.pi * progreso;
      canvas.drawArc(
          Rect.fromCircle(
              center: centro + const Offset(2, 3), radius: radio),
          inicio, barrido, false,
          Paint()
            ..color = Colors.black.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 32);
      canvas.drawArc(
          Rect.fromCircle(center: centro, radius: radio),
          inicio, barrido, false,
          Paint()
            ..color = d.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 30
            ..strokeCap = StrokeCap.butt);
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_PintorTorta3D o) => o.progreso != progreso;
}