import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MonitoreoCompletoScreen extends StatefulWidget {
  const MonitoreoCompletoScreen({super.key});

  @override
  State<MonitoreoCompletoScreen> createState() => _MonitoreoCompletoScreenState();
}

class _MonitoreoCompletoScreenState extends State<MonitoreoCompletoScreen> {
  // Datos de ejemplo de unidades con conductores
  final List<Map<String, dynamic>> _unidades = [
    {
      'id': 'UN-001',
      'nombre': 'Camión A',
      'placa': 'ABC-123',
      'conductor': 'Carlos Mendoza',
      'conductorId': 'REC-001',
      'ruta': 'Ruta 7 - San Sebastián',
      'estado': 'En ruta',
      'capacidad': '8 toneladas',
      'color': const Color(0xFF9333EA),
      'ubicacion': 'Av. El Sol - Cusco',
      'tiempo': 'Hace 10 min',
    },
    {
      'id': 'UN-002',
      'nombre': 'Camión B',
      'placa': 'XYZ-789',
      'conductor': 'Ricardo Díaz',
      'conductorId': 'REC-002',
      'ruta': 'Ruta 3 - Wanchaq',
      'estado': 'En ruta',
      'capacidad': '6 toneladas',
      'color': const Color(0xFF0EA5E9),
      'ubicacion': 'Av. La Cultura - Cusco',
      'tiempo': 'Hace 25 min',
    },
    {
      'id': 'UN-003',
      'nombre': 'Camión C',
      'placa': 'DEF-456',
      'conductor': 'José Torres',
      'conductorId': 'REC-003',
      'ruta': 'Ruta 5 - Santiago',
      'estado': 'En espera',
      'capacidad': '10 toneladas',
      'color': const Color(0xFFF59E0B),
      'ubicacion': 'Base Operativa - Cusco',
      'tiempo': 'Hace 1 h',
    },
    {
      'id': 'UN-004',
      'nombre': 'Camión D',
      'placa': 'GHI-012',
      'conductor': 'Mario Quispe',
      'conductorId': 'REC-004',
      'ruta': 'Ruta 2 - Centro Histórico',
      'estado': 'Mantenimiento',
      'capacidad': '5 toneladas',
      'color': const Color(0xFFEF4444),
      'ubicacion': 'Taller - Cusco',
      'tiempo': 'Hace 2 h',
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
          'Monitoreo de Unidades',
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
            icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
            onPressed: () {
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '🔄 Actualizando unidades...',
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                  backgroundColor: const Color(0xFF9333EA),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Resumen de unidades
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(16),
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildResumenItem(
                  'Total',
                  '${_unidades.length}',
                  Icons.local_shipping_rounded,
                  const Color(0xFF9333EA),
                ),
                _buildResumenItem(
                  'En ruta',
                  _unidades.where((u) => u['estado'] == 'En ruta').length.toString(),
                  Icons.play_circle_rounded,
                  const Color(0xFF10B981),
                ),
                _buildResumenItem(
                  'En espera',
                  _unidades.where((u) => u['estado'] == 'En espera').length.toString(),
                  Icons.pause_circle_rounded,
                  const Color(0xFFF59E0B),
                ),
                _buildResumenItem(
                  'Mantenimiento',
                  _unidades.where((u) => u['estado'] == 'Mantenimiento').length.toString(),
                  Icons.build_rounded,
                  const Color(0xFFEF4444),
                ),
              ],
            ),
          ),

          // Lista de unidades
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _unidades.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final unidad = _unidades[index];
                final color = unidad['color'] as Color;
                final estado = unidad['estado'] as String;
                final bool isActive = estado == 'En ruta' || estado == 'En espera';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: color.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Encabezado: ID y Estado
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.local_shipping_rounded,
                              color: color,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  unidad['nombre'] as String,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${unidad['placa']} · ${unidad['capacidad']}',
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
                              color: _getEstadoColor(estado).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _getEstadoColor(estado).withOpacity(0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _getEstadoColor(estado),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  estado,
                                  style: GoogleFonts.poppins(
                                    color: _getEstadoColor(estado),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Información del conductor
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.05),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF9333EA).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: Color(0xFF9333EA),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Conductor: ${unidad['conductor']}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'ID: ${unidad['conductorId']}',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white.withOpacity(0.3),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Activo',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF10B981),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Detalles de la ruta
                      Row(
                        children: [
                          Icon(
                            Icons.route_rounded,
                            color: Colors.white.withOpacity(0.3),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            unidad['ruta'] as String,
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 11,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.location_on_rounded,
                            color: Colors.white.withOpacity(0.3),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            unidad['ubicacion'] as String,
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      // Tiempo
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            color: Colors.white.withOpacity(0.2),
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Última actualización: ${unidad['tiempo']}',
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.2),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumenItem(String label, String valor, IconData icono, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icono, color: color, size: 18),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.5),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Color _getEstadoColor(String estado) {
    switch (estado) {
      case 'En ruta':
        return const Color(0xFF10B981);
      case 'En espera':
        return const Color(0xFFF59E0B);
      case 'Mantenimiento':
        return const Color(0xFFEF4444);
      case 'Completada':
        return const Color(0xFF4ADE80);
      default:
        return const Color(0xFF9333EA);
    }
  }
}