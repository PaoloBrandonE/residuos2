import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/web_data_table.dart';

class GestionUnidadesScreen extends StatefulWidget {
  const GestionUnidadesScreen({super.key});

  @override
  State<GestionUnidadesScreen> createState() => _GestionUnidadesScreenState();
}

class _GestionUnidadesScreenState extends State<GestionUnidadesScreen> {
  // Datos de ejemplo de unidades
  final List<Map<String, dynamic>> _unidades = [
    {
      'id': 1,
      'nombre': 'Camión A',
      'placa': 'ABC-123',
      'conductor': 'Carlos Mendoza',
      'capacidad': '8 toneladas',
      'estado': 'En ruta',
      'ruta': 'Ruta 7 - San Sebastián',
      'color': const Color(0xFF9333EA),
      'ultimo_mantenimiento': '15/06/2026',
    },
    {
      'id': 2,
      'nombre': 'Camión B',
      'placa': 'XYZ-789',
      'conductor': 'Ricardo Díaz',
      'capacidad': '6 toneladas',
      'estado': 'En ruta',
      'ruta': 'Ruta 3 - Wanchaq',
      'color': const Color(0xFF0EA5E9),
      'ultimo_mantenimiento': '20/06/2026',
    },
    {
      'id': 3,
      'nombre': 'Camión C',
      'placa': 'DEF-456',
      'conductor': 'José Torres',
      'capacidad': '10 toneladas',
      'estado': 'En espera',
      'ruta': 'Ruta 5 - Santiago',
      'color': const Color(0xFFF59E0B),
      'ultimo_mantenimiento': '10/06/2026',
    },
    {
      'id': 4,
      'nombre': 'Camión D',
      'placa': 'GHI-012',
      'conductor': 'Mario Quispe',
      'capacidad': '5 toneladas',
      'estado': 'Mantenimiento',
      'ruta': 'Ruta 2 - Centro Histórico',
      'color': const Color(0xFFEF4444),
      'ultimo_mantenimiento': '01/07/2026',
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
          'Gestión de Unidades',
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
              _mostrarSnack('➕ Nueva unidad - Próximamente', const Color(0xFF9333EA));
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
          // Lista de unidades (DataTable web con búsqueda y paginación)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: WebDataTable<Map<String, dynamic>>(
                data: _unidades,
                searchHint: 'Buscar por nombre, placa, conductor o estado...',
                emptyMessage: 'No hay unidades registradas',
                columns: [
                  DataColumnModel<Map<String, dynamic>>(
                    title: 'Unidad',
                    value: (u) => u['nombre'] as String,
                    builder: (u) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: (u['color'] as Color).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.local_shipping_rounded,
                              color: u['color'] as Color, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u['nombre'] as String,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${u['placa']} · ${u['capacidad']}',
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
                    title: 'Conductor',
                    value: (u) => u['conductor'] as String,
                    builder: (u) => Text(
                      u['conductor'] as String,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  DataColumnModel<Map<String, dynamic>>(
                    title: 'Ruta asignada',
                    value: (u) => u['ruta'] as String,
                    builder: (u) => Text(
                      u['ruta'] as String,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  DataColumnModel<Map<String, dynamic>>(
                    title: 'Últ. mantenimiento',
                    value: (u) => u['ultimo_mantenimiento'] as String,
                    builder: (u) => Text(
                      u['ultimo_mantenimiento'] as String,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  DataColumnModel<Map<String, dynamic>>(
                    title: 'Estado',
                    value: (u) => u['estado'] as String,
                    builder: (u) {
                      final estado = u['estado'] as String;
                      final color = _getEstadoColor(estado);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: color.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              estado,
                              style: GoogleFonts.poppins(
                                color: color,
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
                    value: (u) => '',
                    builder: (u) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.visibility_rounded, size: 16),
                          color: const Color(0xFF9333EA),
                          tooltip: 'Ver detalles',
                          onPressed: () => _mostrarSnack(
                            '📋 Ver detalles de ${u['nombre']}',
                            const Color(0xFF9333EA),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 16),
                          color: const Color(0xFFF59E0B),
                          tooltip: 'Editar',
                          onPressed: () => _mostrarSnack(
                            '✏️ Editar ${u['nombre']} - Próximamente',
                            const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                mobileCard: (unidad) => _buildUnidadMobileCard(unidad),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnidadMobileCard(Map<String, dynamic> unidad) {
    final color = unidad['color'] as Color;
    final estado = unidad['estado'] as String;
    final isActive = estado == 'En ruta' || estado == 'En espera';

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
                child: Icon(Icons.local_shipping_rounded, color: color, size: 24),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _getEstadoColor(estado).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _getEstadoColor(estado).withOpacity(0.3)),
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
          const SizedBox(height: 10),
          Row(
            children: [
              _buildInfoChip(Icons.person_rounded, 'Conductor: ${unidad['conductor']}'),
              const SizedBox(width: 8),
              _buildInfoChip(Icons.route_rounded, unidad['ruta'] as String),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoChip(
                Icons.build_rounded,
                'Mantenimiento: ${unidad['ultimo_mantenimiento']}',
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '🟢 Activo',
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF10B981),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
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

  Color _getEstadoColor(String estado) {
    switch (estado) {
      case 'En ruta':
        return const Color(0xFF10B981);
      case 'En espera':
        return const Color(0xFFF59E0B);
      case 'Mantenimiento':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF9333EA);
    }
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