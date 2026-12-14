import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GestionPermisosScreen extends StatefulWidget {
  const GestionPermisosScreen({super.key});

  @override
  State<GestionPermisosScreen> createState() => _GestionPermisosScreenState();
}

class _GestionPermisosScreenState extends State<GestionPermisosScreen> {
  // Datos de ejemplo para roles y permisos
  final List<Map<String, dynamic>> _roles = [
    {
      'nombre': 'Root',
      'permisos': ['Todos los permisos'],
      'color': const Color(0xFF9333EA),
    },
    {
      'nombre': 'Administrador Municipalidad',
      'permisos': ['Gestionar ciudadanos', 'Gestionar recolectores', 'Ver reportes', 'Monitoreo'],
      'color': const Color(0xFF0EA5E9),
    },
    {
      'nombre': 'Recolector',
      'permisos': ['Ver rutas', 'Compartir ubicación', 'Iniciar ruta', 'Finalizar ruta'],
      'color': const Color(0xFF10B981),
    },
    {
      'nombre': 'Ciudadano',
      'permisos': ['Crear reportes', 'Ver reportes', 'Ver mapa', 'Privacidad'],
      'color': const Color(0xFF4ADE80),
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
          'Gestión de Permisos',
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Roles del Sistema',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Gestiona los permisos asignados a cada rol',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.separated(
                itemCount: _roles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final rol = _roles[index];
                  return _buildRolCard(rol);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRolCard(Map<String, dynamic> rol) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (rol['color'] as Color).withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (rol['color'] as Color).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  color: rol['color'] as Color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  rol['nombre'] as String,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.edit_rounded,
                  color: (rol['color'] as Color).withOpacity(0.6),
                  size: 20,
                ),
                onPressed: () => _editarPermisos(rol),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (rol['permisos'] as List<String>).map((permiso) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (rol['color'] as Color).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (rol['color'] as Color).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  permiso,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 11,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _editarPermisos(Map<String, dynamic> rol) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        // Lista de permisos disponibles (ejemplo)
        final List<String> permisosDisponibles = [
          'Ver dashboard',
          'Gestionar ciudadanos',
          'Gestionar recolectores',
          'Ver reportes',
          'Crear reportes',
          'Monitoreo',
          'Ver rutas',
          'Compartir ubicación',
          'Iniciar ruta',
          'Finalizar ruta',
          'Privacidad',
          'Ver mapa',
          'Gestionar municipios',
          'Gestionar administradores',
        ];

        // Permisos actuales del rol
        List<String> permisosActuales = List.from(rol['permisos'] as List<String>);

        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Editar permisos: ${rol['nombre']}',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      itemCount: permisosDisponibles.length,
                      separatorBuilder: (_, __) => const Divider(
                        color: Colors.white10,
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final permiso = permisosDisponibles[index];
                        final isSelected = permisosActuales.contains(permiso);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: isSelected,
                            onChanged: (value) {
                              setStateModal(() {
                                if (value == true) {
                                  permisosActuales.add(permiso);
                                } else {
                                  permisosActuales.remove(permiso);
                                }
                              });
                            },
                            activeColor: const Color(0xFF9333EA),
                            checkColor: Colors.white,
                          ),
                          title: Text(
                            permiso,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            // Guardar cambios
                            setState(() {
                              rol['permisos'] = permisosActuales;
                            });
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '✅ Permisos actualizados para ${rol['nombre']}',
                                  style: GoogleFonts.poppins(color: Colors.white),
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF9333EA),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            'Guardar cambios',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}