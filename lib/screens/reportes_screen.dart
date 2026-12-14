import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/reporte_service.dart';
import '../models/user_models.dart';
import '../models/reporte_model.dart';  // ← Cambia de reporte_models a reporte_model

typedef UserModel = PerfilUsuarioModel;

class ReportesScreen extends StatefulWidget {
  final UserModel usuario;
  const ReportesScreen({super.key, required this.usuario});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final ReporteService _reporteService = ReporteService();

  List<ReporteModel> _reportes = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarMisReportes();
  }

  Future<void> _cargarMisReportes() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (reportes, error) = await _reporteService.listarMisReportes();

    if (!mounted) return;

    setState(() {
      _cargando = false;
      if (error != null) {
        _error = error;
      } else {
        _reportes = reportes ?? [];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Mis Reportes',
          style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withValues(alpha: 0.6),
            tooltip: 'Actualizar',
            onPressed: _cargarMisReportes,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(
            color: Color(0xFF9333EA), strokeWidth: 2.5),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 60),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _cargarMisReportes,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9333EA),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_reportes.isEmpty) return _buildVacio();

    return RefreshIndicator(
      onRefresh: _cargarMisReportes,
      color: const Color(0xFF9333EA),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        itemCount: _reportes.length,
        itemBuilder: (context, index) =>
            _buildReporteCard(_reportes[index]),
      ),
    );
  }

  Widget _buildVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined,
              color: Colors.white.withValues(alpha: 0.3), size: 60),
          const SizedBox(height: 16),
          Text(
            'No has creado reportes aún',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toca + para reportar un problema',
            style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.3), fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReporteCard(ReporteModel reporte) {
    final Color color = reporte.estadoColor;
    final String? fotoPath = reporte.fotoUrl;
    final String descripcion = reporte.descripcion;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (fotoPath != null && fotoPath.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    fotoPath,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        _iconPlaceholder(color),
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Color(0xFF9333EA)),
                          ),
                        ),
                      );
                    },
                  ),
                )
              else
                _iconPlaceholder(color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reporte.tituloDisplay,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '📍 ${reporte.distrito}',
                      style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  reporte.estado,
                  style: GoogleFonts.poppins(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (descripcion.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              descripcion,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 12),
              const SizedBox(width: 4),
              Text(
                '${reporte.createdAt.day}/${reporte.createdAt.month}/${reporte.createdAt.year}',
                style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
              ),
              const Spacer(),
              Icon(Icons.location_searching_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 12),
              const SizedBox(width: 4),
              Text(
                '${reporte.latitud.toStringAsFixed(4)}, '
                    '${reporte.longitud.toStringAsFixed(4)}',
                style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.3), fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconPlaceholder(Color color) {
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.warning_amber_rounded, color: color, size: 18),
    );
  }
}