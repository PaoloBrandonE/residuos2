import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HorariosScreen extends StatefulWidget {
  const HorariosScreen({super.key});

  @override
  State<HorariosScreen> createState() => _HorariosScreenState();
}

class _HorariosScreenState extends State<HorariosScreen> {
  // Datos de ejemplo de rutas y recolectores
  final List<Map<String, dynamic>> _rutas = [
    {
      'id': 1,
      'nombre': 'Ruta San Sebastián',
      'horario': 'Lunes a Viernes 8:00 AM - 12:00 PM',
      'recolector': 'Juan Pérez',
      'vehiculo': 'Camión A - ABC-123',
      'lat': -13.5183,
      'lng': -71.9781,
      'estado': 'En ruta',
      'color': const Color(0xFF10B981),
    },
    {
      'id': 2,
      'nombre': 'Ruta Wanchaq',
      'horario': 'Martes y Jueves 2:00 PM - 6:00 PM',
      'recolector': 'María Gómez',
      'vehiculo': 'Camión B - XYZ-789',
      'lat': -13.5250,
      'lng': -71.9720,
      'estado': 'En ruta',
      'color': const Color(0xFF0EA5E9),
    },
    {
      'id': 3,
      'nombre': 'Ruta Santiago',
      'horario': 'Lunes, Miércoles y Viernes 7:00 AM - 11:00 AM',
      'recolector': 'Carlos Ruiz',
      'vehiculo': 'Camión C - DEF-456',
      'lat': -13.5310,
      'lng': -71.9750,
      'estado': 'Finalizado',
      'color': const Color(0xFFF59E0B),
    },
    {
      'id': 4,
      'nombre': 'Ruta Cusco Centro',
      'horario': 'Todos los días 6:00 AM - 10:00 AM',
      'recolector': 'Ana Flores',
      'vehiculo': 'Camión D - GHI-012',
      'lat': -13.5160,
      'lng': -71.9820,
      'estado': 'En ruta',
      'color': const Color(0xFF9333EA),
    },
    {
      'id': 5,
      'nombre': 'Ruta La Florida',
      'horario': 'Lunes a Sábado 3:00 PM - 7:00 PM',
      'recolector': 'Pedro Huamán',
      'vehiculo': 'Camión E - JKL-345',
      'lat': -13.5350,
      'lng': -71.9680,
      'estado': 'Programado',
      'color': const Color(0xFF4ADE80),
    },
  ];

  // Mapa
  GoogleMapController? _mapController;
  LatLng _centroInicial = const LatLng(-13.5183, -71.9781);
  double _zoom = 12.0;

  Set<Marker> _marcadores = {};

  @override
  void initState() {
    super.initState();
    _cargarMarcadores();
  }

  void _cargarMarcadores() {
    _marcadores = _rutas.map((ruta) {
      final estado = ruta['estado'] as String;
      final color = ruta['color'] as Color;
      final isEnRuta = estado == 'En ruta';

      return Marker(
        markerId: MarkerId(ruta['id'].toString()),
        position: LatLng(ruta['lat'] as double, ruta['lng'] as double),
        infoWindow: InfoWindow(
          title: ruta['nombre'] as String,
          snippet: 'Recolector: ${ruta['recolector']}\n'
              'Vehículo: ${ruta['vehiculo']}\n'
              'Estado: $estado',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isEnRuta ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange,
        ),
      );
    }).toSet();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text(
          'Horarios de Recolección',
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
              setState(() {
                _cargarMarcadores();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '🔄 Actualizando ubicaciones...',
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
          // Mapa
          Expanded(
            flex: 2,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _centroInicial,
                zoom: _zoom,
              ),
              markers: _marcadores,
              onMapCreated: (controller) {
                _mapController = controller;
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: true,
              mapType: MapType.normal,
            ),
          ),
          // Lista de rutas y horarios
          Expanded(
            flex: 1,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Indicador de arrastre
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Text(
                          'Rutas y Horarios',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4ADE80).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF4ADE80).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4ADE80),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${_rutas.where((r) => r['estado'] == 'En ruta').length} activas',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF4ADE80),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _rutas.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final ruta = _rutas[index];
                        final color = ruta['color'] as Color;
                        final estado = ruta['estado'] as String;
                        final isEnRuta = estado == 'En ruta';

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isEnRuta ? color.withOpacity(0.5) : Colors.white.withOpacity(0.1),
                              width: isEnRuta ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Indicador de estado
                              Container(
                                width: 4,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isEnRuta ? color : Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Información
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          ruta['nombre'] as String,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (isEnRuta ? color : Colors.white.withOpacity(0.1)).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            estado,
                                            style: GoogleFonts.poppins(
                                              color: isEnRuta ? color : Colors.white.withOpacity(0.3),
                                              fontSize: 8,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      ruta['horario'] as String,
                                      style: GoogleFonts.poppins(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 10,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person_rounded,
                                          color: Colors.white.withOpacity(0.3),
                                          size: 12,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          ruta['recolector'] as String,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white.withOpacity(0.5),
                                            fontSize: 10,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.local_shipping_rounded,
                                          color: Colors.white.withOpacity(0.3),
                                          size: 12,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          ruta['vehiculo'] as String,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white.withOpacity(0.4),
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              // Botón de ubicación
                              if (isEnRuta)
                                IconButton(
                                  icon: Icon(
                                    Icons.location_on_rounded,
                                    color: color,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    _mapController?.animateCamera(
                                      CameraUpdate.newCameraPosition(
                                        CameraPosition(
                                          target: LatLng(
                                            ruta['lat'] as double,
                                            ruta['lng'] as double,
                                          ),
                                          zoom: 15,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}