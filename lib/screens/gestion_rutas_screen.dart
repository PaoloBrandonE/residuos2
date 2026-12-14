import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/web_data_table.dart';

class GestionRutasScreen extends StatefulWidget {
  const GestionRutasScreen({super.key});

  @override
  State<GestionRutasScreen> createState() => _GestionRutasScreenState();
}

class _GestionRutasScreenState extends State<GestionRutasScreen> {
  // Datos de ejemplo de rutas
  final List<Map<String, dynamic>> _rutas = [
    {
      'id': 1,
      'nombre': 'Ruta San Sebastián',
      'descripcion': 'Recolección en zona San Sebastián',
      'recolector': 'Juan Pérez',
      'vehiculo': 'Camión A - ABC-123',
      'estado': 'Activa',
      'horario': '8:00 AM - 12:00 PM',
      'dias': 'Lun - Vie',
      'color': const Color(0xFF10B981),
    },
    {
      'id': 2,
      'nombre': 'Ruta Wanchaq',
      'descripcion': 'Recolección en zona Wanchaq',
      'recolector': 'María Gómez',
      'vehiculo': 'Camión B - XYZ-789',
      'estado': 'Activa',
      'horario': '2:00 PM - 6:00 PM',
      'dias': 'Mar - Jue',
      'color': const Color(0xFF0EA5E9),
    },
    {
      'id': 3,
      'nombre': 'Ruta Santiago',
      'descripcion': 'Recolección en zona Santiago',
      'recolector': 'Carlos Ruiz',
      'vehiculo': 'Camión C - DEF-456',
      'estado': 'Inactiva',
      'horario': '7:00 AM - 11:00 AM',
      'dias': 'Lun - Mie - Vie',
      'color': const Color(0xFFF59E0B),
    },
    {
      'id': 4,
      'nombre': 'Ruta Cusco Centro',
      'descripcion': 'Recolección en zona Centro Histórico',
      'recolector': 'Ana Flores',
      'vehiculo': 'Camión D - GHI-012',
      'estado': 'Activa',
      'horario': '6:00 AM - 10:00 AM',
      'dias': 'Lun - Dom',
      'color': const Color(0xFF9333EA),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text(
          'Gestión de Rutas',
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
            icon: const Icon(Icons.add_rounded, color: Color(0xFF9333EA)),
            onPressed: () {
              _mostrarSnack('➕ Nueva ruta - Próximamente', const Color(0xFF9333EA));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: WebDataTable<Map<String, dynamic>>(
          data: _rutas,
          searchHint: 'Buscar por nombre, recolector, vehículo o estado...',
          emptyMessage: 'No hay rutas registradas',
          columns: [
            DataColumnModel<Map<String, dynamic>>(
              title: 'Ruta',
              value: (r) => r['nombre'] as String,
              builder: (r) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: (r['color'] as Color).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.route_rounded,
                        color: r['color'] as Color, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['nombre'] as String,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        r['descripcion'] as String,
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            DataColumnModel<Map<String, dynamic>>(
              title: 'Recolector',
              value: (r) => r['recolector'] as String,
              builder: (r) => Text(
                r['recolector'] as String,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12.5,
                ),
              ),
            ),
            DataColumnModel<Map<String, dynamic>>(
              title: 'Vehículo',
              value: (r) => r['vehiculo'] as String,
              builder: (r) => Text(
                r['vehiculo'] as String,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ),
            DataColumnModel<Map<String, dynamic>>(
              title: 'Horario',
              value: (r) =>
                  '${r['horario']} ${r['dias']}',
              builder: (r) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r['horario'] as String,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    r['dias'] as String,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            DataColumnModel<Map<String, dynamic>>(
              title: 'Estado',
              value: (r) => r['estado'] as String,
              builder: (r) {
                final isActive = r['estado'] == 'Activa';
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: (isActive
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444))
                        .withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isActive
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444))
                          .withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        r['estado'] as String,
                        style: GoogleFonts.poppins(
                          color: isActive
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            DataColumnModel<Map<String, dynamic>>(
              title: 'Acciones',
              value: (r) => '',
              builder: (r) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.visibility_rounded, size: 16),
                    color: const Color(0xFF9333EA),
                    tooltip: 'Ver detalles',
                    onPressed: () => _mostrarSnack(
                      '📋 Ver detalles de ${r['nombre']}',
                      const Color(0xFF9333EA),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    color: const Color(0xFFF59E0B),
                    tooltip: 'Editar',
                    onPressed: () => _mostrarSnack(
                      '✏️ Editar ${r['nombre']} - Próximamente',
                      const Color(0xFFF59E0B),
                    ),
                  ),
                ],
              ),
            ),
          ],
          mobileCard: (ruta) => _buildMobileCard(ruta),
        ),
      ),
    );
  }

  Widget _buildMobileCard(Map<String, dynamic> ruta) {
    final color = ruta['color'] as Color;
    final isActive = ruta['estado'] == 'Activa';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.route_rounded, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ruta['nombre'] as String,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      ruta['descripcion'] as String,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                      .withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                        .withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ruta['estado'] as String,
                      style: GoogleFonts.poppins(
                        color: isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildInfoChip(Icons.schedule_rounded, ruta['horario'] as String),
              const SizedBox(width: 8),
              _buildInfoChip(Icons.calendar_today_rounded, ruta['dias'] as String),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildInfoChip(Icons.person_rounded, ruta['recolector'] as String),
              const SizedBox(width: 8),
              _buildInfoChip(Icons.local_shipping_rounded, ruta['vehiculo'] as String),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icono, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: Colors.white.withOpacity(0.4), size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.6),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarSnack(String mensaje, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}