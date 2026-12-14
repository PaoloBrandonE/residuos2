import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class VerReportesCompletosScreen extends StatelessWidget {
  const VerReportesCompletosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Datos de ejemplo de reportes
    final List<Map<String, dynamic>> reportes = [
      {
        'titulo': 'Contenedor rebalsado - Av. Perú',
        'usuario': 'Ana Martínez',
        'direccion': 'Av. Perú 123, Cusco',
        'estado': 'Pendiente',
        'tiempo': 'Hace 1 h',
        'color': const Color(0xFFEF4444),
      },
      {
        'titulo': 'Mal olor en el mercado San Pedro',
        'usuario': 'Luis Fernández',
        'direccion': 'Mercado San Pedro, Cusco',
        'estado': 'En proceso',
        'tiempo': 'Hace 2 h',
        'color': const Color(0xFFF59E0B),
      },
      {
        'titulo': 'Basura acumulada - Calle Lima',
        'usuario': 'Carmen Rojas',
        'direccion': 'Calle Lima 456, Cusco',
        'estado': 'Resuelto',
        'tiempo': 'Hace 3 h',
        'color': const Color(0xFF10B981),
      },
      {
        'titulo': 'Punto de reciclaje sin recoger',
        'usuario': 'Pedro Gutiérrez',
        'direccion': 'Parque La Floresta, Cusco',
        'estado': 'Pendiente',
        'tiempo': 'Hace 4 h',
        'color': const Color(0xFFEF4444),
      },
      {
        'titulo': 'Contenedor dañado - Av. El Sol',
        'usuario': 'María Torres',
        'direccion': 'Av. El Sol 789, Cusco',
        'estado': 'En proceso',
        'tiempo': 'Hace 5 h',
        'color': const Color(0xFFF59E0B),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text(
          'Todos los Reportes',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded, color: Colors.white54),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: reportes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final reporte = reportes[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (reporte['color'] as Color).withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (reporte['color'] as Color).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.report_problem_rounded,
                    color: reporte['color'] as Color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reporte['titulo'] as String,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${reporte['usuario']} · ${reporte['direccion']}',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _getEstadoColor(reporte['estado'] as String)
                                  .withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _getEstadoColor(reporte['estado'] as String)
                                    .withOpacity(0.4),
                              ),
                            ),
                            child: Text(
                              reporte['estado'] as String,
                              style: GoogleFonts.poppins(
                                color: _getEstadoColor(reporte['estado'] as String),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            reporte['tiempo'] as String,
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.3),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.2),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _getEstadoColor(String estado) {
    switch (estado) {
      case 'Pendiente':
        return const Color(0xFFEF4444);
      case 'En proceso':
        return const Color(0xFFF59E0B);
      case 'Resuelto':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF9333EA);
    }
  }
}