import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/reporte_service.dart';
import '../models/reporte_model.dart';

class ReportesAdminScreen extends StatefulWidget {
  const ReportesAdminScreen({super.key});

  @override
  State<ReportesAdminScreen> createState() => _ReportesAdminScreenState();
}

class _ReportesAdminScreenState extends State<ReportesAdminScreen>
    with SingleTickerProviderStateMixin {
  final ReporteService _reporteService = ReporteService();

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  bool _cargando = true;
  String? _error;
  String _filtroEstado = 'Todos';
  String _filtroOrden = 'Más Recientes';
  String _busqueda = '';
  final TextEditingController _controlBusqueda = TextEditingController();

  List<ReporteModel> _reportes = [];

  final _estados = ['Todos', 'Pendiente', 'En Proceso', 'Resuelto', 'Rechazado'];
  final _ordenes = ['Más Recientes', 'Más Antiguos', 'Pendientes Primero'];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _cargarReportes();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _controlBusqueda.dispose();
    super.dispose();
  }

  Future<void> _cargarReportes() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (reportes, error) = await _reporteService.listarReportes(
      estado: _filtroEstado != 'Todos' ? _filtroEstado : null,
    );

    if (!mounted) return;

    setState(() {
      _cargando = false;
      if (error != null) {
        _error = error;
      } else {
        _reportes = reportes ?? [];
      }
    });
    _fadeCtrl.forward(from: 0);
  }

  List<ReporteModel> get _reportesFiltrados {
    var resultado = _reportes.where((r) {
      if (_busqueda.isNotEmpty) {
        final bus = _busqueda.toLowerCase();
        final titulo = (r.titulo ?? '').toLowerCase();
        final desc = r.descripcion.toLowerCase();
        if (!titulo.contains(bus) && !desc.contains(bus)) return false;
      }
      return true;
    }).toList();

    switch (_filtroOrden) {
      case 'Más Antiguos':
        resultado.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'Pendientes Primero':
        resultado.sort((a, b) {
          final ordEstado = {'Pendiente': 0, 'En Proceso': 1, 'Resuelto': 2, 'Rechazado': 3};
          return (ordEstado[a.estado] ?? 99).compareTo(ordEstado[b.estado] ?? 99);
        });
        break;
      default:
        resultado.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return resultado;
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'Pendiente':
        return const Color(0xFFF59E0B);
      case 'En Proceso':
        return const Color(0xFF0EA5E9);
      case 'Resuelto':
        return const Color(0xFF10B981);
      case 'Rechazado':
        return const Color(0xFFEF4444);
      default:
        return Colors.white;
    }
  }

  IconData _iconoEstado(String estado) {
    switch (estado) {
      case 'Pendiente':
        return Icons.hourglass_empty_rounded;
      case 'En Proceso':
        return Icons.sync_rounded;
      case 'Resuelto':
        return Icons.check_circle_rounded;
      case 'Rechazado':
        return Icons.cancel_rounded;
      default:
        return Icons.circle_outlined;
    }
  }

  Future<void> _cambiarEstado(ReporteModel reporte) async {
    final estados = ['Pendiente', 'En Proceso', 'Resuelto'];
    final idx = estados.indexOf(reporte.estado);
    if (idx == -1 || idx == estados.length - 1) {
      _snack('El reporte no puede avanzar a un nuevo estado',
          const Color(0xFFF59E0B));
      return;
    }
    final nuevoEstado = estados[idx + 1];

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Cambiar estado',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text(
            '¿Cambiar de "${reporte.estado}" a "$nuevoEstado"?',
            style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar',
                style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.5))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _colorEstado(nuevoEstado),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text('Confirmar',
                style: GoogleFonts.poppins(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmado != true) return;

    final (_, error) = await _reporteService.actualizarEstado(
      reporte.idReporte,
      nuevoEstado,
    );

    if (!mounted) return;

    if (error != null) {
      _snack('Error al actualizar: $error', const Color(0xFFEF4444));
    } else {
      _snack('✅ Estado actualizado a "$nuevoEstado"',
          _colorEstado(nuevoEstado));
      _cargarReportes();
    }
  }

  void _verDetalle(ReporteModel r) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DetalleReporteScreen(
          reporte: r,
          onCambiarEstado: () => _cambiarEstado(r),
        ),
      ),
    );
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(color: Colors.white)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reportes Ciudadanos',
                style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            Text('Vista Administrador',
                style: GoogleFonts.poppins(
                    fontSize: 10, color: Colors.white.withValues(alpha: 0.4))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withValues(alpha: 0.6),
            onPressed: _cargarReportes,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _cargando
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF9333EA), strokeWidth: 2.5))
          : _error != null
          ? _buildError()
          : FadeTransition(
          opacity: _fadeAnim, child: _buildCuerpo()),
    );
  }

  Widget _buildError() => Center(
    child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_rounded,
              color: Colors.white.withValues(alpha: 0.3), size: 56),
          const SizedBox(height: 16),
          Text('No se pudo cargar los reportes',
              style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.6), fontSize: 15)),
          const SizedBox(height: 8),
          Text('Verifica tu conexión e intenta de nuevo',
              style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.35), fontSize: 12)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _cargarReportes,
            icon: const Icon(Icons.refresh_rounded),
            label: Text('Reintentar',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9333EA),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
  );

  Widget _buildCuerpo() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          color: Colors.white.withValues(alpha: 0.02),
          child: Row(children: [
            _statChip('${_reportes.length}', 'Total',
                const Color(0xFF9333EA), Icons.assignment_rounded),
            const SizedBox(width: 8),
            _statChip(
                '${_reportes.where((r) => r.estado == 'Pendiente').length}',
                'Pendientes', const Color(0xFFF59E0B),
                Icons.hourglass_empty_rounded),
            const SizedBox(width: 8),
            _statChip(
                '${_reportes.where((r) => r.estado == 'En Proceso').length}',
                'En Proceso', const Color(0xFF0EA5E9),
                Icons.sync_rounded),
            const SizedBox(width: 8),
            _statChip(
                '${_reportes.where((r) => r.estado == 'Resuelto').length}',
                'Resueltos', const Color(0xFF10B981),
                Icons.check_circle_rounded),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: TextField(
            controller: _controlBusqueda,
            onChanged: (v) => setState(() => _busqueda = v),
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Buscar por título o descripción...',
              hintStyle: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded,
                  color: Colors.white.withValues(alpha: 0.4), size: 20),
              suffixIcon: _busqueda.isNotEmpty
                  ? GestureDetector(
                onTap: () {
                  _controlBusqueda.clear();
                  setState(() => _busqueda = '');
                },
                child: Icon(Icons.close_rounded,
                    color: Colors.white.withValues(alpha: 0.4), size: 18),
              )
                  : null,
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                const BorderSide(color: Color(0xFF9333EA), width: 1.5),
              ),
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(children: [
              SizedBox(
                width: 170,
                child: _dropdown(
                    valor: _filtroEstado,
                    opciones: _estados,
                    icono: Icons.filter_list_rounded,
                    onChange: (v) {
                      setState(() => _filtroEstado = v!);
                      _cargarReportes();
                    }),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 190,
                child: _dropdown(
                    valor: _filtroOrden,
                    opciones: _ordenes,
                    icono: Icons.sort_rounded,
                    onChange: (v) =>
                        setState(() => _filtroOrden = v!)),
              ),
            ]),
          ),
        ),
        Expanded(
          child: _reportesFiltrados.isEmpty
              ? _buildVacio()
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            physics: const BouncingScrollPhysics(),
            itemCount: _reportesFiltrados.length,
            itemBuilder: (_, i) =>
                _tarjetaReporte(_reportesFiltrados[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildVacio() => Center(
    child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_rounded,
              color: Colors.white.withValues(alpha: 0.2), size: 60),
          const SizedBox(height: 16),
          Text('Sin reportes',
              style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('No hay reportes con los filtros seleccionados.',
              style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 12)),
        ]),
  );

  Widget _statChip(String v, String l, Color c, IconData i) => Expanded(
    child: Container(
      padding:
      const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Icon(i, color: c, size: 16),
        const SizedBox(height: 3),
        Text(v,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800)),
        Text(l,
            style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 9),
            overflow: TextOverflow.ellipsis),
      ]),
    ),
  );

  Widget _dropdown({
    required String valor,
    required List<String> opciones,
    required IconData icono,
    required ValueChanged<String?> onChange,
  }) =>
      Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: valor,
            isExpanded: true,
            dropdownColor: const Color(0xFF1A1A2E),
            icon: const Icon(Icons.expand_more_rounded,
                color: Colors.white38, size: 18),
            style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.85)),
            items: opciones
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
            onChanged: onChange,
          ),
        ),
      );

  Widget _tarjetaReporte(ReporteModel r) {
    final color = r.estadoColor;
    final foto = r.fotoUrl;

    return GestureDetector(
      onTap: () => _verDetalle(r),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (foto != null && foto.isNotEmpty)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17)),
                child: Image.network(
                  foto,
                  width: double.infinity,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _placeholderFoto(color),
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF9333EA)),
                      ),
                    );
                  },
                ),
              )
            else
              _placeholderFoto(color),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          (r.titulo ?? '').isNotEmpty
                              ? r.titulo!
                              : 'Reporte sin título',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  _iconoEstado(r.estado),
                                  color: color,
                                  size: 11),
                              const SizedBox(width: 4),
                              Text(r.estado,
                                  style: GoogleFonts.poppins(
                                      color: color,
                                      fontSize: 10,
                                      fontWeight:
                                      FontWeight.w700)),
                            ]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(r.descripcion,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 12,
                          height: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 12, runSpacing: 6, children: [
                    if (r.zona != null)
                      _meta(
                          Icons.location_on_outlined,
                          r.zona!,
                          const Color(0xFF0EA5E9)),
                    _meta(
                        Icons.calendar_today_rounded,
                        '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                        Colors.white.withValues(alpha: 0.4)),
                    _meta(
                        Icons.person_outline_rounded,
                        r.userId != null
                            ? 'ID: ${r.userId!.length > 8 ? r.userId!.substring(0, 8) : r.userId!}…'
                            : 'Anónimo',
                        Colors.white.withValues(alpha: 0.4)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(Icons.my_location_rounded,
                        color: Colors.white.withValues(alpha: 0.25),
                        size: 12),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${r.latitud.toStringAsFixed(5)}, '
                            '${r.longitud.toStringAsFixed(5)}',
                        style: GoogleFonts.poppins(
                            color: Colors.white.withValues(alpha: 0.3),
                            fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (r.estado != 'Resuelto' &&
                        r.estado != 'Rechazado')
                      GestureDetector(
                        onTap: () => _cambiarEstado(r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: color.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.update_rounded,
                                    color: color, size: 13),
                                const SizedBox(width: 4),
                                Text('Actualizar',
                                    style: GoogleFonts.poppins(
                                        color: color,
                                        fontSize: 10,
                                        fontWeight:
                                        FontWeight.w700)),
                              ]),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderFoto(Color color) => Container(
    height: 80,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius:
      const BorderRadius.vertical(top: Radius.circular(17)),
    ),
    child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined,
                color: color.withValues(alpha: 0.4), size: 28),
            const SizedBox(width: 8),
            Text('Sin fotografía',
                style: GoogleFonts.poppins(
                    color: color.withValues(alpha: 0.4), fontSize: 12)),
          ],
        )),
  );

  Widget _meta(IconData icono, String texto, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icono, color: color, size: 13),
      const SizedBox(width: 4),
      Text(texto,
          style: GoogleFonts.poppins(color: color, fontSize: 11)),
    ],
  );
}

class _DetalleReporteScreen extends StatelessWidget {
  final ReporteModel reporte;
  final VoidCallback onCambiarEstado;

  const _DetalleReporteScreen({
    required this.reporte,
    required this.onCambiarEstado,
  });

  Color _colorEstado(String e) {
    switch (e) {
      case 'Pendiente':
        return const Color(0xFFF59E0B);
      case 'En Proceso':
        return const Color(0xFF0EA5E9);
      case 'Resuelto':
        return const Color(0xFF10B981);
      case 'Rechazado':
        return const Color(0xFFEF4444);
      default:
        return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(reporte.estado);
    final foto = reporte.fotoUrl;
    final estado = reporte.estado;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Detalle del Reporte',
            style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (foto != null && foto.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  foto,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _sinFoto(color),
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF9333EA)),
                      ),
                    );
                  },
                ),
              )
            else
              _sinFoto(color),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: Text(
                  (reporte.titulo ?? '').isNotEmpty
                      ? reporte.titulo!
                      : 'Reporte sin título',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Text(estado,
                    style: GoogleFonts.poppins(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 16),
            _seccion('Descripción', Icons.description_outlined,
                reporte.descripcion),
            const SizedBox(height: 14),
            _tarjetaInfo([
              if (reporte.zona != null)
                _InfoFila(
                    Icons.location_city_rounded,
                    'Zona',
                    reporte.zona!,
                    const Color(0xFF0EA5E9)),
              _InfoFila(
                  Icons.calendar_today_rounded,
                  'Fecha de creación',
                  '${reporte.createdAt.day}/${reporte.createdAt.month}/${reporte.createdAt.year}',
                  Colors.white.withValues(alpha: 0.5)),
              if (reporte.userId != null)
                _InfoFila(
                    Icons.person_outline_rounded,
                    'ID Ciudadano',
                    reporte.userId!,
                    Colors.white.withValues(alpha: 0.5)),
              if (reporte.resueltoPor != null)
                _InfoFila(
                    Icons.check_circle_outline_rounded,
                    'Resuelto por',
                    reporte.resueltoPor!,
                    const Color(0xFF10B981)),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5E9).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.my_location_rounded,
                        color: Color(0xFF0EA5E9), size: 16),
                    const SizedBox(width: 8),
                    Text('Ubicación Geográfica',
                        style: GoogleFonts.poppins(
                            color: const Color(0xFF0EA5E9),
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                        child: _coordenada('Latitud',
                            reporte.latitud.toStringAsFixed(6))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _coordenada('Longitud',
                            reporte.longitud.toStringAsFixed(6))),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                      'Presiona "Ver en mapa" para visualizar la ubicación.',
                      style: GoogleFonts.poppins(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 10)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (estado != 'Resuelto' && estado != 'Rechazado')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    onCambiarEstado();
                  },
                  icon: const Icon(Icons.update_rounded, size: 18),
                  label: Text(
                      estado == 'Pendiente'
                          ? 'Marcar como En Proceso'
                          : 'Marcar como Resuelto',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            if (estado == 'Resuelto' || estado == 'Rechazado')
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                ),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                          estado == 'Resuelto'
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: estado == 'Resuelto'
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                          size: 18),
                      const SizedBox(width: 8),
                      Text(
                          estado == 'Resuelto'
                              ? 'Reporte resuelto'
                              : 'Reporte rechazado',
                          style: GoogleFonts.poppins(
                              color: estado == 'Resuelto'
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                              fontWeight: FontWeight.w700)),
                    ]),
              ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _sinFoto(Color color) => Container(
    height: 160,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.2)),
    ),
    child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_camera_outlined,
                color: color.withValues(alpha: 0.4), size: 44),
            const SizedBox(height: 8),
            Text('No se adjuntó fotografía',
                style: GoogleFonts.poppins(
                    color: color.withValues(alpha: 0.5), fontSize: 13)),
          ],
        )),
  );

  Widget _seccion(
      String titulo, IconData icono, String contenido) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icono, color: const Color(0xFF9333EA), size: 16),
          const SizedBox(width: 8),
          Text(titulo,
              style: GoogleFonts.poppins(
                  color: const Color(0xFF9333EA),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1)),
        ]),
        const SizedBox(height: 6),
        Text(contenido,
            style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
                height: 1.6)),
      ]);

  Widget _tarjetaInfo(List<_InfoFila> filas) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
    ),
    child: Column(
        children: filas
            .map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(f.icono, color: f.color, size: 16),
                const SizedBox(width: 10),
                Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(f.label,
                          style: GoogleFonts.poppins(
                              color: Colors.white
                                  .withValues(alpha: 0.4),
                              fontSize: 10)),
                      const SizedBox(height: 2),
                      Text(f.valor,
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight:
                              FontWeight.w600)),
                    ]),
              ]),
        ))
            .toList()),
  );

  Widget _coordenada(String label, String valor) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 10)),
          const SizedBox(height: 4),
          Text(valor,
              style: GoogleFonts.poppins(
                  color: const Color(0xFF0EA5E9),
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
        ]),
  );
}

class _InfoFila {
  final IconData icono;
  final String label, valor;
  final Color color;
  const _InfoFila(this.icono, this.label, this.valor, this.color);
}