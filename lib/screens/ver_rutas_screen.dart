import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class VerRutasScreen extends StatelessWidget {
  const VerRutasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Datos de ejemplo de rutas completadas
    final List<Map<String, dynamic>> rutas = [
      {
        'nombre': 'Ruta San Sebastián',
        'recolector': 'Juan Pérez',
        'puntos': 8,
        'estado': 'Completada',
        'tiempo': '2:30 PM',
        'color': const Color(0xFF10B981),
      },
      {
        'nombre': 'Ruta Wanchaq',
        'recolector': 'María Gómez',
        'puntos': 6,
        'estado': 'Completada',
        'tiempo': '1:45 PM',
        'color': const Color(0xFF4ADE80),
      },
      {
        'nombre': 'Ruta Santiago',
        'recolector': 'Carlos Ruiz',
        'puntos': 5,
        'estado': 'Completada',
        'tiempo': '12:30 PM',
        'color': const Color(0xFF0EA5E9),
      },
      {
        'nombre': 'Ruta Cusco Centro',
        'recolector': 'Ana Flores',
        'puntos': 10,
        'estado': 'En proceso',
        'tiempo': '3:00 PM',
        'color': const Color(0xFFF59E0B),
      },
      {
        'nombre': 'Ruta La Florida',
        'recolector': 'Pedro Huamán',
        'puntos': 7,
        'estado': 'Completada',
        'tiempo': '11:15 AM',
        'color': const Color(0xFF9333EA),
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text(
          'Todas las Rutas',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: rutas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final ruta = rutas[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (ruta['color'] as Color).withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (ruta['color'] as Color).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.route_rounded,
                    color: ruta['color'] as Color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ruta['nombre'] as String,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Recolector: ${ruta['recolector']} · ${ruta['puntos']} puntos',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (ruta['estado'] == 'Completada')
                              ? const Color(0xFF10B981).withOpacity(0.2)
                              : const Color(0xFFF59E0B).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: (ruta['estado'] == 'Completada')
                                ? const Color(0xFF10B981).withOpacity(0.4)
                                : const Color(0xFFF59E0B).withOpacity(0.4),
                          ),
                        ),
                        child: Text(
                          ruta['estado'] as String,
                          style: GoogleFonts.poppins(
                            color: (ruta['estado'] == 'Completada')
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF59E0B),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  ruta['tiempo'] as String,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}