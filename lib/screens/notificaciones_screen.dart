import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/notificaciones_service.dart';

// ══════════════════════════════════════════════════════════════════
// NOTIFICACIONES — bandeja en tiempo real desde el backend
// Endpoints: GET /api/notificaciones, PATCH /api/notificaciones/:id/leida
// ══════════════════════════════════════════════════════════════════
class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key});

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  final _service = NotificacionesService();

  List<NotificacionModel> _items = [];
  bool _cargando = true;
  String? _error;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _cargarNotificaciones();
  }

  Future<void> _cargarNotificaciones() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    final (items, total, error) = await _service.listarNotificaciones();

    if (!mounted) return;
    setState(() {
      _cargando = false;
      if (error != null) {
        _error = error;
      } else {
        _items = items ?? [];
        _total = total;
      }
    });
  }

  Future<void> _marcarTodasLeidas() async {
    final error = await _service.marcarTodasLeidas();
    if (!mounted) return;

    if (error == null) {
      setState(() {
        for (final n in _items) {
          n.leida = true;
        }
      });
      _snack('Todas las notificaciones marcadas como leídas', const Color(0xFF10B981));
    } else {
      _snack(error, const Color(0xFFDC2626));
    }
  }

  Future<void> _marcarUnaLeida(NotificacionModel notif) async {
    if (notif.leida) return;

    final error = await _service.marcarLeida(notif.id);
    if (!mounted) return;

    if (error == null) {
      setState(() => notif.leida = true);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg,
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final noLeidas = _items.where((n) => !n.leida).length;
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Notificaciones',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
        actions: [
          if (noLeidas > 0)
            TextButton(
              onPressed: _cargando ? null : _marcarTodasLeidas,
              child: Text('Marcar leídas',
                  style: GoogleFonts.poppins(
                      color: const Color(0xFFB06EF5),
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withOpacity(0.6),
            onPressed: _cargarNotificaciones,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final noLeidas = _items.where((n) => !n.leida).length;
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(
            color: Color(0xFF9333EA), strokeWidth: 2.5),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_rounded,
                  color: Colors.white.withOpacity(0.3), size: 60),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.5), fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _cargarNotificaciones,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9333EA),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_rounded,
                color: Colors.white.withOpacity(0.3), size: 60),
            const SizedBox(height: 16),
            Text(
              'No tienes notificaciones',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Las alertas de rutas y reportes aparecerán aquí',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.3), fontSize: 12),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFF9333EA),
      onRefresh: _cargarNotificaciones,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Text('$_total notificaciones',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
              if (noLeidas > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF9333EA).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('$noLeidas sin leer',
                      style: GoogleFonts.poppins(
                          color: const Color(0xFFB06EF5),
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          ..._items.map((n) => _buildNotificacionItem(n)),
        ],
      ),
    );
  }

  Widget _buildNotificacionItem(NotificacionModel n) {
    final color = _colorNotif(n.tipo);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _marcarUnaLeida(n),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: n.leida
              ? Colors.white.withOpacity(0.03)
              : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: n.leida
                ? Colors.white.withOpacity(0.06)
                : color.withOpacity(0.3),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_iconoNotif(n.tipo), color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.titulo,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: n.leida ? FontWeight.w400 : FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    n.mensaje,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.55), fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n.tiempoRelativo,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.35), fontSize: 10),
                  ),
                ],
              ),
            ),
            if (!n.leida)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4),
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  Color _colorNotif(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'ruta':
      case 'recoleccion':
        return const Color(0xFF10B981);
      case 'alerta':
      case 'geocerca':
        return const Color(0xFFF59E0B);
      case 'reporte':
        return const Color(0xFF0EA5E9);
      default:
        return const Color(0xFF9333EA);
    }
  }

  IconData _iconoNotif(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'ruta':
      case 'recoleccion':
        return Icons.local_shipping_rounded;
      case 'alerta':
      case 'geocerca':
        return Icons.warning_amber_rounded;
      case 'reporte':
        return Icons.assignment_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }
}