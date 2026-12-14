import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_client.dart';

class EstadisticasMunicipalesScreen extends StatefulWidget {
  const EstadisticasMunicipalesScreen({super.key});
  @override
  State<EstadisticasMunicipalesScreen> createState() => _EstadisticasMunicipalesScreenState();
}

class _EstadisticasMunicipalesScreenState extends State<EstadisticasMunicipalesScreen> {
  Map<String, dynamic>? _usuarios, _rutas, _residuos, _alertas;
  String? _error;
  bool _cargando = true;

  @override
  void initState() { super.initState(); _cargar(); }

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await ApiClient.get(path, requireAuth: true);
    if (!response.success) throw Exception(response.error ?? 'No se pudo cargar $path');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> _cargar() async {
    setState(() { _cargando = true; _error = null; });
    try {
      final datos = await Future.wait([_get('/api/estadisticas/usuarios'), _get('/api/estadisticas/rutas'), _get('/api/estadisticas/residuos'), _get('/api/estadisticas/alertas')]);
      if (!mounted) return;
      setState(() { _usuarios = datos[0]; _rutas = datos[1]; _residuos = datos[2]; _alertas = datos[3]; _cargando = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  List<Map<String, dynamic>> _lista(dynamic value) => (value as List? ?? []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
  String _valor(dynamic value) => value?.toString() ?? '0';

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0D0D1A),
    appBar: AppBar(backgroundColor: Colors.white.withOpacity(.05), title: Text('Estadísticas municipales', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16)), actions: [IconButton(onPressed: _cargando ? null : _cargar, icon: const Icon(Icons.refresh_rounded))]),
    body: _cargando ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 12), ElevatedButton(onPressed: _cargar, child: const Text('Reintentar'))]))) : RefreshIndicator(onRefresh: _cargar, child: ListView(padding: const EdgeInsets.all(16), children: [_usuariosPanel(), _rutasPanel(), _residuosPanel(), _alertasPanel()])),
  );

  Widget _panel(String titulo, IconData icono, Color color, List<Widget> contenido) => Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icono, color: color), const SizedBox(width: 8), Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15))]), const SizedBox(height: 14), ...contenido]));
  Widget _fila(String etiqueta, dynamic valor) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(children: [Expanded(child: Text(etiqueta, style: GoogleFonts.poppins(color: Colors.white60, fontSize: 12))), Text(_valor(valor), style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))]));

  Widget _usuariosPanel() { final d = _usuarios!['usuarios'] as Map? ?? {}; return _panel('Usuarios', Icons.people_rounded, const Color(0xFF9333EA), [_fila('Total', d['total']), _fila('Activos', d['activos']), _fila('Inactivos', d['inactivos']), ..._lista(d['porRol']).map((x) => _fila(x['nombre'], x['total']))]); }
  Widget _rutasPanel() { final d = _rutas!; return _panel('Rutas', Icons.route_rounded, const Color(0xFF10B981), [_fila('Total', d['total']), _fila('Activas', d['activas']), _fila('Inactivas', d['inactivas']), _fila('Promedio de puntos por ruta', d['promedioPuntosPorRuta'])]); }
  Widget _residuosPanel() { final d = _residuos!; final reportes = d['reportesCiudadanos'] as Map? ?? {}; return _panel('Residuos e incidencias', Icons.recycling_rounded, const Color(0xFF0EA5E9), [_fila('Kg registrados', d['totalKg']), _fila('Recolecciones registradas', d['totalRecolecciones']), _fila('Reportes ciudadanos', reportes['total']), const SizedBox(height: 4), Text('Incidencias por tipo', style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)), const SizedBox(height: 6), ..._lista(d['porTipo']).map((x) => _fila(x['tipo'], x['total']))]); }
  Widget _alertasPanel() { final d = _alertas!; return _panel('Alertas', Icons.notifications_active_rounded, const Color(0xFFF59E0B), [_fila('Total', d['total']), _fila('Sin leer', d['sinLeer']), _fila('Generadas hoy', d['hoy']), ..._lista(d['porTipo']).map((x) => _fila(x['nombre'], x['total']))]); }
}
