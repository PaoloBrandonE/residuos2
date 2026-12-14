import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_models.dart';
import '../services/gestor_usuarios_service.dart';

// ══════════════════════════════════════════════════════════════════
// GESTOR GLOBAL DE USUARIOS (rol Root)
//
//   ✔️ Listar usuarios (tabla users vía /api/users)
//   ✔️ Buscar por nombre/email
//   ✔️ Filtrar por rol (dinámico desde /api/roles) y estado
//   ✔️ Ver detalle
//   ✔️ Editar rol y estado
//   ✔️ Cambiar rol (select dinámico) → PATCH /api/users/:id
//   ✔️ Activar/Desactivar → PATCH /api/users/:id/status
//   ✔️ Pull To Refresh
// ══════════════════════════════════════════════════════════════════
class GestorUsuariosScreen extends StatefulWidget {
  const GestorUsuariosScreen({super.key});

  @override
  State<GestorUsuariosScreen> createState() => _GestorUsuariosScreenState();
}

class _GestorUsuariosScreenState extends State<GestorUsuariosScreen> {
  final _service = GestorUsuariosService();
  final _buscadorCtrl = TextEditingController();

  List<GestorUsuarioModel> _usuarios = [];
  List<GestorUsuarioModel> _filtrados = [];
  List<String> _roles = [];

  bool _cargando = true;
  bool _cargandoAccion = false;
  String? _error;

  String _rolSeleccionado = 'Todos';
  String _estadoSeleccionado = 'Todos';

  static const _color = Color(0xFF9333EA);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _buscadorCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final res = await _service.listar();
    if (!mounted) return;
    setState(() {
      _usuarios = res.usuarios;
      _roles = res.roles;
      _error = res.error;
      _cargando = false;
      _aplicarFiltros();
    });
  }

  void _aplicarFiltros() {
    final q = _buscadorCtrl.text.trim().toLowerCase();
    _filtrados = _usuarios.where((u) {
      if (_rolSeleccionado != 'Todos' && u.rol != _rolSeleccionado) return false;
      if (_estadoSeleccionado == 'Activo' && !u.activo) return false;
      if (_estadoSeleccionado == 'Inactivo' && u.activo) return false;
      if (q.isNotEmpty) {
        final ok = u.nombreCompleto.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q);
        if (!ok) return false;
      }
      return true;
    }).toList();
  }

  void _snack(String msg, {bool esError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
      backgroundColor:
          esError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  Future<void> _cambiarRol(GestorUsuarioModel u, String nuevoRol) async {
    if (nuevoRol == u.rol) return;
    setState(() => _cargandoAccion = true);
    final res = await _service.cambiarRol(u.id, nuevoRol);
    if (!mounted) return;
    setState(() => _cargandoAccion = false);
    if (res.ok) {
      setState(() {
        final idx = _usuarios.indexWhere((x) => x.id == u.id);
        if (idx != -1) _usuarios[idx] = u.copyWith(rol: nuevoRol);
        _aplicarFiltros();
      });
      _snack('✅ Rol actualizado a "$nuevoRol"');
    } else {
      _snack('❌ ${res.error}', esError: true);
    }
  }

  Future<void> _cambiarEstado(GestorUsuarioModel u) async {
    final nuevoEstado = !u.activo;
    setState(() => _cargandoAccion = true);
    final res = await _service.cambiarEstado(u.id, nuevoEstado);
    if (!mounted) return;
    setState(() => _cargandoAccion = false);
    if (res.ok) {
      setState(() {
        final idx = _usuarios.indexWhere((x) => x.id == u.id);
        if (idx != -1) _usuarios[idx] = u.copyWith(activo: nuevoEstado);
        _aplicarFiltros();
      });
      _snack(nuevoEstado ? '✅ Usuario activado' : '✅ Usuario desactivado');
    } else {
      _snack('❌ ${res.error}', esError: true);
    }
  }

  String _fmtFecha(DateTime? d) {
    if (d == null) return '—';
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Color _colorRol(String rol) {
    switch (rol) {
      case 'Root':
        return const Color(0xFFDC2626);
      case 'Administrador Municipalidad':
        return const Color(0xFF0EA5E9);
      case 'Recolector':
        return const Color(0xFF10B981);
      default:
        return const Color(0xFF9333EA);
    }
  }

  Widget _buildFiltros() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filtros',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5)),
          const SizedBox(height: 10),
          TextField(
            controller: _buscadorCtrl,
            onChanged: (_) => setState(_aplicarFiltros),
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.white.withOpacity(0.9)),
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o email…',
              hintStyle: GoogleFonts.poppins(
                  fontSize: 12, color: Colors.white.withOpacity(0.3)),
              prefixIcon: Icon(Icons.search_rounded,
                  color: Colors.white.withOpacity(0.4), size: 18),
              suffixIcon: _buscadorCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close_rounded,
                          color: Colors.white.withOpacity(0.4), size: 16),
                      onPressed: () => setState(() {
                        _buscadorCtrl.clear();
                        _aplicarFiltros();
                      }))
                  : null,
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.white.withOpacity(0.1))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _color)),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _dropdown(
                _rolSeleccionado,
                ['Todos', ..._roles],
                (v) => setState(() {
                  _rolSeleccionado = v!;
                  _aplicarFiltros();
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _dropdown(
                _estadoSeleccionado,
                const ['Todos', 'Activo', 'Inactivo'],
                (v) => setState(() {
                  _estadoSeleccionado = v!;
                  _aplicarFiltros();
                }),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _dropdown(
      String valor, List<String> opciones, ValueChanged<String?> onChange) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: valor,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A2E),
          icon: Icon(Icons.expand_more_rounded,
              color: Colors.white.withOpacity(0.4), size: 18),
          style: GoogleFonts.poppins(
              fontSize: 12, color: Colors.white.withOpacity(0.85)),
          items: opciones
              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
              .toList(),
          onChanged: onChange,
        ),
      ),
    );
  }

  Widget _buildLista() {
    if (_filtrados.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Column(children: [
          Icon(Icons.search_off_rounded,
              color: Colors.white.withOpacity(0.2), size: 44),
          const SizedBox(height: 12),
          Text('Sin resultados',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
        ]),
      );
    }
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: _filtrados.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _buildCard(_filtrados[i]),
    );
  }

  Widget _buildCard(GestorUsuarioModel u) {
    final color = _colorRol(u.rol);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar + nombre + email + estado
          Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withOpacity(0.2),
              child: Text(u.avatar,
                  style: GoogleFonts.poppins(
                      color: color, fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(u.nombreCompleto.isNotEmpty
                          ? u.nombreCompleto
                          : u.email,
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (u.activo
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444))
                            .withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(u.activo ? 'Activo' : 'Inactivo',
                          style: GoogleFonts.poppins(
                              color: u.activo
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const SizedBox(height: 2),
                  Text(u.email,
                      style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.45),
                          fontSize: 11),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // Detalle: rol, estado, fecha
          Row(children: [
            Icon(Icons.shield_outlined, color: color, size: 13),
            const SizedBox(width: 4),
            Text(u.rol,
                style: GoogleFonts.poppins(
                    color: color.withOpacity(0.85), fontSize: 11)),
            const SizedBox(width: 14),
            Icon(Icons.calendar_today_outlined,
                color: Colors.white.withOpacity(0.3), size: 12),
            const SizedBox(width: 4),
            Text(_fmtFecha(u.fechaRegistro),
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.4), fontSize: 11)),
          ]),
          const SizedBox(height: 10),
          // Selector de rol + switch de estado
          Row(children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.35)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: u.rol,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1A1A2E),
                    icon: Icon(Icons.expand_more_rounded,
                        color: color.withOpacity(0.7), size: 18),
                    style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: color,
                        fontWeight: FontWeight.w600),
                    items: _roles
                        .map((r) =>
                            DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: _cargandoAccion
                        ? null
                        : (v) {
                            if (v != null) _cambiarRol(u, v);
                          },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Switch(
              value: u.activo,
              activeColor: const Color(0xFF10B981),
              onChanged: _cargandoAccion ? null : (_) => _cambiarEstado(u),
            ),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Usuarios',
              style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
          Text('Gestor global · Root',
              style: GoogleFonts.poppins(
                  fontSize: 10, color: Colors.white.withOpacity(0.4))),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            color: Colors.white.withOpacity(0.6),
            tooltip: 'Actualizar',
            onPressed: _cargar,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _cargar,
          color: _color,
          child: _cargando
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 200),
                    Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF9333EA), strokeWidth: 2.5),
                    ),
                  ],
                )
              : _error != null && _usuarios.isEmpty
                  ? _buildError()
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        _buildFiltros(),
                        const SizedBox(height: 4),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '${_filtrados.length} usuario(s) de ${_usuarios.length}',
                            style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.4)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: _buildLista(),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 160),
        Icon(Icons.error_outline_rounded,
            color: Colors.white.withOpacity(0.4), size: 40),
        const SizedBox(height: 12),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(_error ?? 'Error al cargar usuarios',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.5), fontSize: 13)),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: _cargar,
            icon: const Icon(Icons.refresh_rounded,
                color: Color(0xFF9333EA), size: 18),
            label: Text('Reintentar',
                style: GoogleFonts.poppins(
                    color: const Color(0xFF9333EA),
                    fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}