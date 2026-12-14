import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import '../services/estadisticas_service.dart';

// ══════════════════════════════════════════════════════════════════
// ESTADÍSTICAS DE USUARIOS — datos reales desde backend
// ══════════════════════════════════════════════════════════════════
class EstadisticasUsuariosScreen extends StatefulWidget {
  const EstadisticasUsuariosScreen({super.key});

  @override
  State<EstadisticasUsuariosScreen> createState() =>
      _EstadisticasUsuariosScreenState();
}

class _EstadisticasUsuariosScreenState
    extends State<EstadisticasUsuariosScreen>
    with SingleTickerProviderStateMixin {
  final EstadisticasService _statsService = EstadisticasService();

  late AnimationController _ctrl;
  late Animation<double> _anim;

  bool _cargando = true;
  String? _error;

  // Datos reales desde backend
  List<_DatoCirculo> _porRol = [];
  int _totalUsuarios = 0;
  int _usuariosActivos = 0;
  int _usuariosInactivos = 0;

  // Colores para roles — mapeo de nombres a colores consistentes
  static const _coloresRol = <String, Color>{
    'Administrador': Color(0xFF9333EA),
    'Recolector': Color(0xFF0EA5E9),
    'Ciudadano': Color(0xFF10B981),
    'Sin rol': Color(0xFFF59E0B),
  };

  static const _coloresGraficos = [
    Color(0xFF9333EA),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFF4ADE80),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _cargarDatos();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (data, error) = await _statsService.obtenerEstadisticasUsuarios();

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _error = error;
        _cargando = false;
      });
      return;
    }

    if (data != null) {
      // Mapear distribución por rol
      final roles = data.usuariosPorRol;
      final total = data.totalUsuarios;

      final porRol = <_DatoCirculo>[];
      for (var i = 0; i < roles.length; i++) {
        final item = roles[i];
        final nombre = item['nombre']?.toString() ?? 'Sin rol';
        final valor = (item['total'] as num?)?.toInt() ?? 0;
        final color = _coloresRol[nombre] ??
            _coloresGraficos[i % _coloresGraficos.length];
        porRol.add(_DatoCirculo(nombre, valor, color));
      }

      setState(() {
        _totalUsuarios = total;
        _usuariosActivos = data.usuariosActivos;
        _usuariosInactivos = data.usuariosInactivos;
        _porRol = porRol;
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

  int get _total => _totalUsuarios;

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
        title: Text('Estadísticas · Usuarios',
            style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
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
                        // KPIs rápidos
                        Row(children: [
                          _miniKpi('$_total', 'Total',
                              const Color(0xFF9333EA), Icons.people_rounded),
                          const SizedBox(width: 10),
                          _miniKpi('$_usuariosActivos', 'Activos',
                              const Color(0xFF10B981),
                              Icons.check_circle_rounded),
                          const SizedBox(width: 10),
                          _miniKpi('$_usuariosInactivos', 'Inactivos',
                              const Color(0xFFF59E0B),
                              Icons.cancel_rounded),
                        ]),
                        const SizedBox(height: 24),
                        _titulo('Distribución por Rol'),
                        const SizedBox(height: 16),
                        _tarjeta(
                          child: Column(children: [
                            SizedBox(
                              height: 200,
                              child: _porRol.isEmpty
                                  ? Center(
                                      child: Text('Sin datos de roles',
                                          style: GoogleFonts.poppins(
                                              color: Colors.white
                                                  .withOpacity(0.4))))
                                  : CustomPaint(
                                      painter: _PintorTorta(
                                          datos: _porRol,
                                          progreso: _anim.value),
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('$_total',
                                                style: GoogleFonts.poppins(
                                                    color: Colors.white,
                                                    fontSize: 28,
                                                    fontWeight:
                                                        FontWeight.w800)),
                                            Text('usuarios',
                                                style: GoogleFonts.poppins(
                                                    color: Colors.white
                                                        .withOpacity(0.4),
                                                    fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 16),
                            ..._porRol.map((d) => _filaLeyenda(d)),
                          ]),
                        ),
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

  Widget _titulo(String t) => Text(t,
      style: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700));

  Widget _tarjeta({required Widget child}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: child,
      );

  Widget _miniKpi(
          String valor, String label, Color color, IconData icono) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, color: color, size: 20),
              const SizedBox(height: 6),
              Text(valor,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              Text(label,
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.45),
                      fontSize: 11)),
            ],
          ),
        ),
      );

  Widget _filaLeyenda(_DatoCirculo d) {
    final pct = _total > 0 ? (d.valor / _total * 100).toStringAsFixed(1) : '0';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: d.color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 10),
        Expanded(
            child: Text(d.etiqueta,
                style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 13))),
        Text('${d.valor}',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Text('$pct%',
            style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.4), fontSize: 11)),
      ]),
    );
  }
}

// ── Modelos de datos ─────────────────────────────────────────────
class _DatoCirculo {
  final String etiqueta;
  final int valor;
  final Color color;
  const _DatoCirculo(this.etiqueta, this.valor, this.color);
}

// ── Painter torta ────────────────────────────────────────────────
class _PintorTorta extends CustomPainter {
  final List<_DatoCirculo> datos;
  final double progreso;
  _PintorTorta({required this.datos, required this.progreso});

  @override
  void paint(Canvas canvas, Size size) {
    final total = datos.fold(0, (s, d) => s + d.valor).toDouble();
    if (total == 0) return;
    final centro = Offset(size.width / 2, size.height / 2);
    final radio = math.min(size.width, size.height) / 2 - 10;
    var anguloInicio = -math.pi / 2;

    for (final d in datos) {
      final barrido = (d.valor / total) * 2 * math.pi * progreso;
      final paint = Paint()
        ..color = d.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 28
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
          Rect.fromCircle(center: centro, radius: radio),
          anguloInicio,
          barrido,
          false,
          paint);
      anguloInicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_PintorTorta o) => o.progreso != progreso;
}