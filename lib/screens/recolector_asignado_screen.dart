import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RecolectorAsignadoScreen extends StatelessWidget {
  const RecolectorAsignadoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Datos de ejemplo del recolector asignado
    final Map<String, dynamic> recolector = {
      'nombre': 'Juan Pérez',
      'zona': 'San Sebastián',
      'horario': '8:00 AM - 12:00 PM',
      'dias': 'Lunes a Viernes',
      'vehiculo': 'Camión A - ABC-123',
      'telefono': '+51 984 123 456',
      'estado': 'Activo',
    };

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text(
          'Mi Recolector Asignado',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Tarjeta principal del recolector
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4C1D95), Color(0xFF1E1B4B)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF7C3AED).withOpacity(0.35),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.4),
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF10B981),
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recolector['nombre'] as String,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Activo',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF10B981),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Información del recolector
            _buildInfoCard(
              icono: Icons.location_on_rounded,
              titulo: 'Zona',
              valor: recolector['zona'] as String,
              color: const Color(0xFF0EA5E9),
            ),
            const SizedBox(height: 12),
            _buildInfoCard(
              icono: Icons.schedule_rounded,
              titulo: 'Horario',
              valor: recolector['horario'] as String,
              color: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 12),
            _buildInfoCard(
              icono: Icons.calendar_today_rounded,
              titulo: 'Días de recolección',
              valor: recolector['dias'] as String,
              color: const Color(0xFF4ADE80),
            ),
            const SizedBox(height: 12),
            _buildInfoCard(
              icono: Icons.local_shipping_rounded,
              titulo: 'Vehículo',
              valor: recolector['vehiculo'] as String,
              color: const Color(0xFF9333EA),
            ),
            const SizedBox(height: 12),
            _buildInfoCard(
              icono: Icons.phone_rounded,
              titulo: 'Contacto',
              valor: recolector['telefono'] as String,
              color: const Color(0xFF10B981),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icono,
    required String titulo,
    required String valor,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}