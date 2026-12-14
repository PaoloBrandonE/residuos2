import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/reporte_model.dart';
import '../services/reporte_service.dart';
import '../widgets/web_data_table.dart';

/// MVPP - MALOS TRABAJOS (Administrador Municipal)
/// Reutiliza ReporteService y ReporteModel sin modificar backend.
class MalosTrabajosScreen extends StatefulWidget {
  const MalosTrabajosScreen({super.key});

  @override
  State<MalosTrabajosScreen> createState() => _MalosTrabajosScreenState();
}

class _MalosTrabajosScreenState extends State<MalosTrabajosScreen> {
  final ReporteService _service = ReporteService();
  List<ReporteModel> _items = [];
  bool _cargando = true;
  String? _error;

  static const _estados = ['Pendiente', 'En Proceso', 'Atendido', 'Rechazado'];

  Color estadoColor(String e) {
    if (e == 'En Proceso') return const Color(0xFF0EA5E9);
    if (e == 'Atendido' || e == 'Resuelto') return const Color(0xFF10B981);
    if (e == 'Rechazado') return const Color(0xFFEF4444);
    return const Color(0xFFF59E0B);
  }

  IconData estadoIcono(String e) {
    if (e == 'En Proceso') return Icons.sync_rounded;
    if (e == 'Atendido' || e == 'Resuelto') return Icons.check_circle_rounded;
    if (e == 'Rechazado') return Icons.cancel_rounded;
    return Icons.hourglass_empty_rounded;
  }

  Future<void> _cargar() async {
    setState(() { _cargando = true; _error = null; });
    final (r, err) = await _service.listarReportes();
    if (!mounted) return;
    setState(() {
      _cargando = false;
      if (err != null) { _error = err; } else { _items = r ?? []; }
    });
  }

  @override
  void initState() { super.initState(); _cargar(); }

  void _snack(String m, Color c) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(m, style: GoogleFonts.poppins(color: Colors.white)),
      backgroundColor: c, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  Future<void> _cambiarEstado(ReporteModel re, String nuevo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Cambiar estado',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text('Cambiar de "${re.estado}" a "$nuevo"?',
            style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: Text('Cancelar', style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.5)))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: estadoColor(nuevo),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: Text('Confirmar', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final (_, err) = await _service.actualizarEstado(re.idReporte, nuevo);
    if (!mounted) return;
    if (err != null) {
      _snack('Error: $err', const Color(0xFFEF4444));
    } else {
      _snack('Estado actualizado a "$nuevo"', estadoColor(nuevo));
      _cargar();
    }
  }

  void _verDetalle(ReporteModel re) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false, initialChildSize: 0.85, maxChildSize: 0.95,
        builder: (_, sc) => Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            controller: sc,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(re.tituloDisplay,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(children: [
                Icon(estadoIcono(re.estado), color: estadoColor(re.estado), size: 16),
                const SizedBox(width: 6),
                Text(re.estado, style: GoogleFonts.poppins(color: estadoColor(re.estado), fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
              const Divider(color: Colors.white12, height: 24),
              if (re.fotoUrl != null) ...[
                ClipRRect(borderRadius: BorderRadius.circular(14),
                    child: Image.network(re.fotoUrl!, height: 180, width: double.infinity, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(height: 180, color: Colors.white.withValues(alpha: 0.06)))),
                const SizedBox(height: 16),
              ],
              _info(Icons.person_rounded, 'Ciudadano', re.userId ?? 'Ciudadano'),
              _info(Icons.location_city_rounded, 'Distrito', re.distrito),
              _info(Icons.calendar_today_rounded, 'Fecha', '${re.createdAt.day}/${re.createdAt.month}/${re.createdAt.year}'),
              _info(Icons.notes_rounded, 'Descripcion', re.descripcion),
              const SizedBox(height: 20),
              Text('Cambiar estado', style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8,
                  children: _estados.map((e) {
                    final activo = e == re.estado;
                    return GestureDetector(
                      onTap: activo ? null : () => _cambiarEstado(re, e),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: estadoColor(e).withValues(alpha: activo ? 0.25 : 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: estadoColor(e).withValues(alpha: activo ? 0.8 : 0.3)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(estadoIcono(e), color: estadoColor(e), size: 14),
                          const SizedBox(width: 4),
                          Text(e, style: GoogleFonts.poppins(color: estadoColor(e), fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    );
                  }).toList()),
              if (re.estado != 'Atendido' && re.estado != 'Resuelto') ...[
                const SizedBox(height: 16),
                SizedBox(width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _cambiarEstado(re, 'Atendido'),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text('Marcar como resuelto', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    )),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _info(IconData icono, String label, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, color: Colors.white.withValues(alpha: 0.4), size: 18),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.4), fontSize: 10.5)),
          Text(valor, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
        ])),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.05), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18), onPressed: () => Navigator.pop(context)),
        title: Text('Malos Trabajos', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded, size: 20), color: Colors.white.withValues(alpha: 0.6),
            onPressed: _cargando ? null : _cargar)],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF9333EA), strokeWidth: 2.5))
          : _error != null
          ? _buildError()
          : _items.isEmpty
          ? _buildVacio()
          : RefreshIndicator(
              color: const Color(0xFF9333EA),
              onRefresh: _cargar,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: WebDataTable<ReporteModel>(
                  data: _items,
                  searchHint: 'Buscar por título, descripción, distrito o estado...',
                  emptyMessage: 'No hay malos trabajos registrados',
                  columns: [
                    DataColumnModel<ReporteModel>(
                      title: 'Reporte',
                      value: (r) => r.tituloDisplay,
                      builder: (r) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: r.fotoUrl != null
                                ? Image.network(r.fotoUrl!, width: 42, height: 42,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        Container(width: 42, height: 42,
                                            color: Colors.white.withValues(alpha: 0.06)))
                                : Container(width: 42, height: 42,
                                    color: Colors.white.withValues(alpha: 0.06),
                                    child: const Icon(Icons.report_gmailerrorred_rounded,
                                        color: Colors.white38, size: 20)),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.tituloDisplay,
                                  style: GoogleFonts.poppins(color: Colors.white,
                                      fontSize: 13, fontWeight: FontWeight.w600),
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(r.descripcion,
                                  style: GoogleFonts.poppins(
                                      color: Colors.white.withValues(alpha: 0.4),
                                      fontSize: 10.5),
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ],
                      ),
                    ),
                    DataColumnModel<ReporteModel>(
                      title: 'Ciudadano',
                      value: (r) => r.userId ?? '',
                      builder: (r) => Text(r.userId ?? 'Ciudadano',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
                    ),
                    DataColumnModel<ReporteModel>(
                      title: 'Distrito',
                      value: (r) => r.distrito,
                      builder: (r) => Text(r.distrito,
                          style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                    ),
                    DataColumnModel<ReporteModel>(
                      title: 'Fecha',
                      value: (r) => '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                      builder: (r) => Text(
                          '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                          style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                    ),
                    DataColumnModel<ReporteModel>(
                      title: 'Estado',
                      value: (r) => r.estado,
                      builder: (r) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: estadoColor(r.estado).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: estadoColor(r.estado).withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(estadoIcono(r.estado), color: estadoColor(r.estado), size: 13),
                            const SizedBox(width: 4),
                            Text(r.estado,
                                style: GoogleFonts.poppins(
                                    color: estadoColor(r.estado), fontSize: 10.5,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    DataColumnModel<ReporteModel>(
                      title: 'Acciones',
                      value: (r) => '',
                      builder: (r) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_rounded, size: 16),
                            color: const Color(0xFF9333EA),
                            tooltip: 'Ver detalle',
                            onPressed: () => _verDetalle(r),
                          ),
                          IconButton(
                            icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                            color: const Color(0xFF10B981),
                            tooltip: 'Marcar resuelto',
                            onPressed: r.estado == 'Atendido' || r.estado == 'Resuelto'
                                ? null
                                : () => _cambiarEstado(r, 'Atendido'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  mobileCard: (re) => _tarjeta(re),
                ),
              ),
            ),
    );
  }

  Widget _buildError() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.cloud_off_rounded, color: Colors.white.withValues(alpha: 0.3), size: 56),
      const SizedBox(height: 16),
      Text('No se pudo cargar', style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.6), fontSize: 15)),
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: _cargar, icon: const Icon(Icons.refresh_rounded),
        label: Text('Reintentar', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF9333EA),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
    ]),
  );

  Widget _buildVacio() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.verified_outlined, color: Colors.white.withValues(alpha: 0.2), size: 60),
      const SizedBox(height: 16),
      Text('Sin malos trabajos', style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.5), fontSize: 16, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _tarjeta(ReporteModel re) {
    return GestureDetector(
      onTap: () => _verDetalle(re),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: re.fotoUrl != null
                ? Image.network(re.fotoUrl!, width: 64, height: 64, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(width: 64, height: 64, color: Colors.white.withValues(alpha: 0.06)))
                : Container(width: 64, height: 64, color: Colors.white.withValues(alpha: 0.06),
                    child: const Icon(Icons.report_gmailerrorred_rounded, color: Colors.white38)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(re.tituloDisplay, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(re.descripcion, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.45), fontSize: 11),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Row(children: [
              Icon(estadoIcono(re.estado), color: estadoColor(re.estado), size: 13),
              const SizedBox(width: 4),
              Text(re.estado, style: GoogleFonts.poppins(color: estadoColor(re.estado), fontSize: 10.5, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(re.distrito, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.35), fontSize: 10.5)),
            ]),
          ])),
          Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.2)),
        ]),
      ),
    );
  }
}