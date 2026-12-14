import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/user_management_service.dart';
import '../models/user_models.dart';

const double _kWebBreakpoint = 800;

// ══════════════════════════════════════════════════════════════════
// GESTIÓN DE USUARIOS — Admin completo
// Ubicación: lib/screens/gestion_usuarios_screen.dart
// ══════════════════════════════════════════════════════════════════
class GestionUsuariosScreen extends StatefulWidget {
  final dynamic adminActual;
  const GestionUsuariosScreen({super.key, required this.adminActual});

  @override
  State<GestionUsuariosScreen> createState() => _GestionUsuariosScreenState();
}

class _GestionUsuariosScreenState extends State<GestionUsuariosScreen>
    with SingleTickerProviderStateMixin {
  final _service = UserManagementService();

  List<UsuarioModel> _todos     = [];
  List<UsuarioModel> _filtrados = [];
  bool    _cargando          = true;
  String? _error;
  bool    _modoGrid          = false;

  String        _rolSeleccionado  = 'Todos';
  String        _estadoFiltro     = 'Todos';   // ← NUEVO filtro por estado
  DateTimeRange? _rangoFechas;
  final _buscadorCtrl = TextEditingController();

  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  static const _rolesDisponibles  = ['Todos','ADMIN','USUARIO','INVITADO','MUNICIPALIDAD'];
  static const _estadosDisponibles= ['Todos','Activo','Inactivo'];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        duration: const Duration(milliseconds: 500), vsync: this);
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _cargarUsuarios();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _buscadorCtrl.dispose();
    super.dispose();
  }

  // ── Carga ────────────────────────────────────────────────────
  Future<void> _cargarUsuarios() async {
    setState(() { _cargando = true; _error = null; });
    try {
      final (usuarios, error) = await _service.listarUsuarios();
      if (error != null) {
        setState(() {
          _error = error;
          _cargando = false;
        });
        return;
      }
      setState(() {
        _todos = usuarios ?? [];
        _aplicarFiltros();
        _cargando = false;
      });
      _fadeCtrl.forward(from: 0);
    } catch (e) {
      setState(() {
        _error = 'No se pudo cargar la lista de usuarios: $e';
        _cargando = false;
      });
    }
  }

  // ── Filtros ──────────────────────────────────────────────────
  void _aplicarFiltros() {
    final busqueda = _buscadorCtrl.text.trim().toLowerCase();
    _filtrados = _todos.where((u) {
      // Rol
      if (_rolSeleccionado != 'Todos' && u.rol.nombre != _rolSeleccionado)
        return false;
      // Estado
      if (_estadoFiltro == 'Activo'   && !u.estado) return false;
      if (_estadoFiltro == 'Inactivo' &&  u.estado) return false;
      // Fechas
      if (_rangoFechas != null) {
        final fin = _rangoFechas!.end
            .add(const Duration(hours: 23, minutes: 59, seconds: 59));
        if (u.fechaRegistro.isBefore(_rangoFechas!.start) ||
            u.fechaRegistro.isAfter(fin)) return false;
      }
      // Búsqueda
      if (busqueda.isNotEmpty) {
        final ok = u.nombreCompleto.toLowerCase().contains(busqueda) ||
            u.correo.toLowerCase().contains(busqueda) ||
            u.telefono.toLowerCase().contains(busqueda);
        if (!ok) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        if (a.estado != b.estado) return a.estado ? -1 : 1;
        return b.fechaRegistro.compareTo(a.fechaRegistro);
      });
  }

  void _limpiarFiltros() {
    setState(() {
      _rolSeleccionado = 'Todos';
      _estadoFiltro    = 'Todos';
      _rangoFechas     = null;
      _buscadorCtrl.clear();
      _aplicarFiltros();
    });
  }

  // ── Acciones ─────────────────────────────────────────────────
  Future<void> _confirmarDeshabilitar(UsuarioModel u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogConfirmacion(usuario: u),
    );
    if (ok != true) return;
    setState(() { u.estado = false; _aplicarFiltros(); });
    final (_, error) = await _service.desactivarUsuario(u.idUsuario.toString());
    if (error != null && mounted) {
      setState(() { u.estado = true; _aplicarFiltros(); });
      _snack('Error al deshabilitar el usuario: $error', esError: true);
    } else if (mounted) {
      _snack('${u.nombreCompleto} fue deshabilitado.');
    }
  }

  Future<void> _confirmarHabilitar(UsuarioModel u) async {
    setState(() { u.estado = true; _aplicarFiltros(); });
    final (_, error) = await _service.activarUsuario(u.idUsuario.toString());
    if (error != null && mounted) {
      setState(() { u.estado = false; _aplicarFiltros(); });
      _snack('Error al habilitar el usuario: $error', esError: true);
    } else if (mounted) {
      _snack('${u.nombreCompleto} fue habilitado.');
    }
  }

  void _snack(String msg, {bool esError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor:
      esError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  Future<void> _seleccionarFechas() async {
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _rangoFechas,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF9333EA),
            onPrimary: Colors.white,
            surface: Color(0xFF1A1A2E),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (rango != null) setState(() { _rangoFechas = rango; _aplicarFiltros(); });
  }

  // ── Estadísticas ─────────────────────────────────────────────
  int get _totalActivos   => _filtrados.where((u) =>  u.estado).length;
  int get _totalInactivos => _filtrados.where((u) => !u.estado).length;

  Map<String, int> get _porRol {
    final m = <String, int>{};
    for (final u in _filtrados) {
      m[u.rol.nombre] = (m[u.rol.nombre] ?? 0) + 1;
    }
    return m;
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final esWeb = MediaQuery.of(context).size.width >= _kWebBreakpoint;
    if (esWeb) return _buildWebBlockedScreen();
    return _buildMobileScreen();
  }

  // ── Web bloqueado ────────────────────────────────────────────
  Widget _buildWebBlockedScreen() => Scaffold(
    backgroundColor: const Color(0xFF0D0D1A),
    appBar: AppBar(
      backgroundColor: Colors.white.withOpacity(0.05),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text('Gestión de Usuarios',
          style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
    ),
    body: Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.phone_android_rounded,
            color: Colors.white.withOpacity(0.3), size: 80),
        const SizedBox(height: 24),
        Text('📱 Solo disponible en móvil',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.8))),
        const SizedBox(height: 12),
        Text('Esta pantalla es exclusiva\npara dispositivos móviles.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                fontSize: 14, color: Colors.white.withOpacity(0.5))),
        const SizedBox(height: 32),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
          label: Text('Volver al dashboard',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF9333EA),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ]),
    ),
  );

  // ── Pantalla móvil ───────────────────────────────────────────
  Widget _buildMobileScreen() => Scaffold(
    backgroundColor: const Color(0xFF0D0D1A),
    appBar: _buildAppBar(),
    body: SafeArea(
      child: _cargando
          ? const Center(child: CircularProgressIndicator(
          color: Color(0xFF9333EA), strokeWidth: 2.5))
          : _error != null
          ? _buildError()
          : FadeTransition(
        opacity: _fadeAnim,
        child: _buildContenido(),
      ),
    ),
  );

  PreferredSizeWidget _buildAppBar() => AppBar(
    backgroundColor: Colors.white.withOpacity(0.05),
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded,
          color: Colors.white, size: 18),
      onPressed: () => Navigator.pop(context),
    ),
    title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Gestión de Usuarios',
          style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      Text('Solo administradores',
          style: GoogleFonts.poppins(
              fontSize: 10, color: Colors.white.withOpacity(0.4))),
    ]),
    actions: [
      // Toggle lista / grid
      IconButton(
        icon: Icon(_modoGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
            size: 20),
        color: Colors.white.withOpacity(0.6),
        tooltip: _modoGrid ? 'Vista lista' : 'Vista cuadrícula',
        onPressed: () => setState(() => _modoGrid = !_modoGrid),
      ),
      IconButton(
        icon: const Icon(Icons.refresh_rounded, size: 20),
        color: Colors.white.withOpacity(0.6),
        tooltip: 'Actualizar',
        onPressed: _cargarUsuarios,
      ),
    ],
  );

  Widget _buildError() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.error_outline_rounded,
          color: Colors.white.withOpacity(0.4), size: 40),
      const SizedBox(height: 12),
      Text(_error!,
          style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.5), fontSize: 14)),
      const SizedBox(height: 16),
      TextButton.icon(
        onPressed: _cargarUsuarios,
        icon: const Icon(Icons.refresh_rounded,
            color: Color(0xFF9333EA), size: 18),
        label: Text('Reintentar',
            style: GoogleFonts.poppins(
                color: const Color(0xFF9333EA), fontWeight: FontWeight.w600)),
      ),
    ]),
  );

  Widget _buildContenido() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    children: [
      // Estadísticas resumidas
      _buildEstadisticas(),
      const SizedBox(height: 14),
      // Distribución por rol (mini gráfico de barras)
      if (_todos.isNotEmpty) _buildDistribucionRoles(),
      const SizedBox(height: 14),
      // Panel de filtros
      _buildPanelFiltros(),
      const SizedBox(height: 12),
      // Chips filtros activos
      _buildChipsFiltrosActivos(),
      // Resultado
      if (_filtrados.isEmpty)
        _buildVacio()
      else if (_modoGrid)
        _buildGrilla()
      else
        _buildLista(),
    ],
  );

  // ── Estadísticas ─────────────────────────────────────────────
  Widget _buildEstadisticas() => Row(children: [
    _statChip('${_filtrados.length}', 'Total',
        Icons.people_rounded, const Color(0xFF9333EA)),
    const SizedBox(width: 10),
    _statChip('$_totalActivos', 'Activos',
        Icons.check_circle_rounded, const Color(0xFF10B981)),
    const SizedBox(width: 10),
    _statChip('$_totalInactivos', 'Inactivos',
        Icons.cancel_rounded, const Color(0xFFEF4444)),
  ]);

  Widget _statChip(String v, String l, IconData i, Color c) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: c.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withOpacity(0.2)),
      ),
      child: Row(children: [
        Icon(i, color: c, size: 18),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v,
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          Text(l,
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.45), fontSize: 10)),
        ]),
      ]),
    ),
  );

  // ── Distribución por rol ─────────────────────────────────────
  Widget _buildDistribucionRoles() {
    final colores = {
      'ADMIN'        : const Color(0xFF9333EA),
      'MUNICIPALIDAD': const Color(0xFF0EA5E9),
      'USUARIO'      : const Color(0xFF10B981),
      'INVITADO'     : const Color(0xFFF59E0B),
    };
    final total = _todos.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Distribución por Rol',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        // Barra apilada
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 12,
            child: Row(
              children: colores.entries.map((e) {
                final count = _todos
                    .where((u) => u.rol.nombre == e.key)
                    .length;
                final pct = total > 0 ? count / total : 0.0;
                if (pct == 0) return const SizedBox.shrink();
                return Expanded(
                  flex: (pct * 1000).round(),
                  child: Container(color: e.value),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Leyenda
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: colores.entries.map((e) {
            final count = _todos
                .where((u) => u.rol.nombre == e.key)
                .length;
            if (count == 0) return const SizedBox.shrink();
            return Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                      color: e.value,
                      borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 5),
              Text('${e.key} ($count)',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.55),
                      fontSize: 11)),
            ]);
          }).toList(),
        ),
      ]),
    );
  }

  // ── Panel de filtros ─────────────────────────────────────────
  Widget _buildPanelFiltros() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Filtros',
          style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5)),
      const SizedBox(height: 12),
      // Búsqueda
      TextFormField(
        controller: _buscadorCtrl,
        style: GoogleFonts.poppins(
            fontSize: 13, color: Colors.white.withOpacity(0.9)),
        onChanged: (_) => setState(_aplicarFiltros),
        decoration: InputDecoration(
          hintText: 'Buscar por nombre, correo o teléfono…',
          hintStyle: GoogleFonts.poppins(
              fontSize: 12, color: Colors.white.withOpacity(0.3)),
          prefixIcon: Icon(Icons.search_rounded,
              color: Colors.white.withOpacity(0.4), size: 18),
          suffixIcon: _buscadorCtrl.text.isNotEmpty
              ? IconButton(
              icon: Icon(Icons.close_rounded,
                  color: Colors.white.withOpacity(0.4), size: 16),
              onPressed: () =>
                  setState(() { _buscadorCtrl.clear(); _aplicarFiltros(); }))
              : null,
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF9333EA))),
          contentPadding:
          const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        // Dropdown Rol
        Expanded(child: _dropdown(_rolSeleccionado, _rolesDisponibles,
                (v) => setState(() { _rolSeleccionado = v!; _aplicarFiltros(); }))),
        const SizedBox(width: 10),
        // Dropdown Estado
        Expanded(child: _dropdown(_estadoFiltro, _estadosDisponibles,
                (v) => setState(() { _estadoFiltro = v!; _aplicarFiltros(); }))),
      ]),
      const SizedBox(height: 10),
      // Selector de fechas
      GestureDetector(
        onTap: _seleccionarFechas,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: _rangoFechas != null
                ? const Color(0xFF9333EA).withOpacity(0.15)
                : Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _rangoFechas != null
                  ? const Color(0xFF9333EA).withOpacity(0.4)
                  : Colors.white.withOpacity(0.1),
            ),
          ),
          child: Row(children: [
            Icon(Icons.date_range_rounded,
                color: _rangoFechas != null
                    ? const Color(0xFFB06EF5)
                    : Colors.white.withOpacity(0.4),
                size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _rangoFechas != null
                    ? '${_fmt(_rangoFechas!.start)} – ${_fmt(_rangoFechas!.end)}'
                    : 'Filtrar por fecha de registro',
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: _rangoFechas != null
                        ? const Color(0xFFB06EF5)
                        : Colors.white.withOpacity(0.45)),
              ),
            ),
            if (_rangoFechas != null)
              GestureDetector(
                onTap: () =>
                    setState(() { _rangoFechas = null; _aplicarFiltros(); }),
                child: Icon(Icons.close_rounded,
                    color: const Color(0xFFB06EF5).withOpacity(0.7),
                    size: 16),
              ),
          ]),
        ),
      ),
    ]),
  );

  Widget _dropdown(
      String valor,
      List<String> opciones,
      ValueChanged<String?> onChange,
      ) =>
      Container(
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

  // ── Chips de filtros activos ──────────────────────────────────
  Widget _buildChipsFiltrosActivos() {
    final hay = _rolSeleccionado != 'Todos' ||
        _estadoFiltro != 'Todos' ||
        _rangoFechas != null ||
        _buscadorCtrl.text.isNotEmpty;
    if (!hay) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Text('${_filtrados.length} resultado(s)',
            style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.4), fontSize: 11)),
        const Spacer(),
        GestureDetector(
          onTap: _limpiarFiltros,
          child: Text('Limpiar todo',
              style: GoogleFonts.poppins(
                  color: const Color(0xFF9333EA),
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ── Lista ────────────────────────────────────────────────────
  Widget _buildLista() => ListView.separated(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: _filtrados.length,
    separatorBuilder: (_, __) => const SizedBox(height: 10),
    itemBuilder: (_, i) => _TarjetaUsuario(
      usuario: _filtrados[i],
      onDeshabilitar: () => _confirmarDeshabilitar(_filtrados[i]),
      onHabilitar   : () => _confirmarHabilitar(_filtrados[i]),
    ),
  );

  // ── Grilla ───────────────────────────────────────────────────
  Widget _buildGrilla() => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.85,
    ),
    itemCount: _filtrados.length,
    itemBuilder: (_, i) => _TarjetaUsuarioGrid(
      usuario: _filtrados[i],
      onDeshabilitar: () => _confirmarDeshabilitar(_filtrados[i]),
      onHabilitar   : () => _confirmarHabilitar(_filtrados[i]),
    ),
  );

  Widget _buildVacio() => Padding(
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
      const SizedBox(height: 4),
      Text('Ajusta los filtros para ver usuarios.',
          style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.3), fontSize: 12)),
    ]),
  );

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}';
}

// ══════════════════════════════════════════════════
// TARJETA DE USUARIO — lista
// ══════════════════════════════════════════════════
class _TarjetaUsuario extends StatelessWidget {
  final UsuarioModel usuario;
  final VoidCallback onDeshabilitar;
  final VoidCallback onHabilitar;
  const _TarjetaUsuario({
    required this.usuario,
    required this.onDeshabilitar,
    required this.onHabilitar,
  });

  Color get _colorRol {
    switch (usuario.rol.nombre) {
      case 'ADMIN':         return const Color(0xFF9333EA);
      case 'MUNICIPALIDAD': return const Color(0xFF0EA5E9);
      case 'USUARIO':       return const Color(0xFF10B981);
      default:              return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activo = usuario.estado;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => DetalleUsuarioScreen(
          usuario: usuario,
          onDeshabilitar: onDeshabilitar,
          onHabilitar: onHabilitar,
        ),
      )),
      child: AnimatedOpacity(
        opacity: activo ? 1.0 : 0.55,
        duration: const Duration(milliseconds: 300),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: activo
                  ? Colors.white.withOpacity(0.08)
                  : Colors.white.withOpacity(0.04),
            ),
          ),
          child: Column(children: [
            Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _colorRol.withOpacity(0.2),
                child: Text(usuario.avatar,
                    style: GoogleFonts.poppins(
                        color: _colorRol,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(usuario.nombreCompleto,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis),
                      ),
                      _badgeEstado(activo),
                    ]),
                    const SizedBox(height: 2),
                    Text(usuario.correo,
                        style: GoogleFonts.poppins(
                            color: Colors.white.withOpacity(0.45),
                            fontSize: 11),
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.3), size: 20),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _meta(Icons.shield_outlined, usuario.rol.nombre, _colorRol),
              const SizedBox(width: 12),
              _meta(Icons.location_on_outlined, usuario.zona.nombre,
                  const Color(0xFF0EA5E9)),
              const SizedBox(width: 12),
              _meta(Icons.calendar_today_outlined,
                  _fmtFecha(usuario.fechaRegistro),
                  Colors.white.withOpacity(0.4)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _meta(Icons.phone_outlined, usuario.telefono,
                  Colors.white.withOpacity(0.4)),
              const Spacer(),
              activo
                  ? _BotonDeshabilitar(onTap: onDeshabilitar)
                  : _BotonHabilitar(onTap: onHabilitar),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _badgeEstado(bool activo) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: activo
          ? const Color(0xFF10B981).withOpacity(0.15)
          : const Color(0xFFEF4444).withOpacity(0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(activo ? 'Activo' : 'Inactivo',
        style: GoogleFonts.poppins(
            color: activo
                ? const Color(0xFF10B981)
                : const Color(0xFFEF4444),
            fontSize: 10,
            fontWeight: FontWeight.w700)),
  );

  Widget _meta(IconData icono, String texto, Color color) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, color: color, size: 13),
        const SizedBox(width: 4),
        Flexible(
          child: Text(texto,
              style: GoogleFonts.poppins(
                  color: color.withOpacity(0.85), fontSize: 11),
              overflow: TextOverflow.ellipsis),
        ),
      ]);

  String _fmtFecha(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
}

// ── Tarjeta grid ─────────────────────────────────────────────────
class _TarjetaUsuarioGrid extends StatelessWidget {
  final UsuarioModel usuario;
  final VoidCallback onDeshabilitar;
  final VoidCallback onHabilitar;
  const _TarjetaUsuarioGrid({
    required this.usuario,
    required this.onDeshabilitar,
    required this.onHabilitar,
  });

  Color get _colorRol {
    switch (usuario.rol.nombre) {
      case 'ADMIN':         return const Color(0xFF9333EA);
      case 'MUNICIPALIDAD': return const Color(0xFF0EA5E9);
      case 'USUARIO':       return const Color(0xFF10B981);
      default:              return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activo = usuario.estado;
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
        builder: (_) => DetalleUsuarioScreen(
          usuario: usuario,
          onDeshabilitar: onDeshabilitar,
          onHabilitar: onHabilitar,
        ),
      )),
      child: AnimatedOpacity(
        opacity: activo ? 1.0 : 0.5,
        duration: const Duration(milliseconds: 300),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Avatar + estado
              Stack(
                alignment: Alignment.topRight,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: _colorRol.withOpacity(0.2),
                    child: Text(usuario.avatar,
                        style: GoogleFonts.poppins(
                            color: _colorRol,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: activo
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFF0D0D1A), width: 2),
                    ),
                  ),
                ],
              ),
              // Nombre
              Text(usuario.nombreCompleto,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              // Rol
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _colorRol.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(usuario.rol.nombre,
                    style: GoogleFonts.poppins(
                        color: _colorRol,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
              // Botón
              activo
                  ? _BotonDeshabilitar(onTap: onDeshabilitar)
                  : _BotonHabilitar(onTap: onHabilitar),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// BOTONES CON ANIMACIÓN
// ══════════════════════════════════════════════════
class _BotonDeshabilitar extends StatefulWidget {
  final VoidCallback onTap;
  const _BotonDeshabilitar({required this.onTap});
  @override State<_BotonDeshabilitar> createState() => _BDState();
}
class _BDState extends State<_BotonDeshabilitar>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _s;
  @override void initState() {
    super.initState();
    _c = AnimationController(duration: const Duration(milliseconds: 120), vsync: this);
    _s = Tween<double>(begin:1, end:.94).animate(CurvedAnimation(parent:_c, curve:Curves.easeIn));
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext ctx) => GestureDetector(
    onTapDown: (_) => _c.forward(),
    onTapUp: (_) { _c.reverse(); widget.onTap(); },
    onTapCancel: () => _c.reverse(),
    child: ScaleTransition(scale: _s, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.block_rounded, color: Color(0xFFEF4444), size: 14),
        const SizedBox(width: 5),
        Text('Deshabilitar', style: GoogleFonts.poppins(
            color: const Color(0xFFEF4444), fontSize: 11,
            fontWeight: FontWeight.w700)),
      ]),
    )),
  );
}

class _BotonHabilitar extends StatefulWidget {
  final VoidCallback onTap;
  const _BotonHabilitar({required this.onTap});
  @override State<_BotonHabilitar> createState() => _BHState();
}
class _BHState extends State<_BotonHabilitar>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _s;
  @override void initState() {
    super.initState();
    _c = AnimationController(duration: const Duration(milliseconds: 120), vsync: this);
    _s = Tween<double>(begin:1, end:.94).animate(CurvedAnimation(parent:_c, curve:Curves.easeIn));
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override Widget build(BuildContext ctx) => GestureDetector(
    onTapDown: (_) => _c.forward(),
    onTapUp: (_) { _c.reverse(); widget.onTap(); },
    onTapCancel: () => _c.reverse(),
    child: ScaleTransition(scale: _s, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 14),
        const SizedBox(width: 5),
        Text('Habilitar', style: GoogleFonts.poppins(
            color: const Color(0xFF10B981), fontSize: 11,
            fontWeight: FontWeight.w700)),
      ]),
    )),
  );
}

// ══════════════════════════════════════════════════
// DIÁLOGO DE CONFIRMACIÓN
// ══════════════════════════════════════════════════
class _DialogConfirmacion extends StatelessWidget {
  final UsuarioModel usuario;
  const _DialogConfirmacion({required this.usuario});
  @override
  Widget build(BuildContext ctx) => AlertDialog(
    backgroundColor: const Color(0xFF1A1A2E),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    title: Row(children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.warning_amber_rounded,
            color: Color(0xFFEF4444), size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text('¿Deshabilitar usuario?',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700)),
      ),
    ]),
    content: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Estás a punto de deshabilitar a:',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.55), fontSize: 13)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(usuario.nombreCompleto,
                  style: GoogleFonts.poppins(color: Colors.white,
                      fontSize: 14, fontWeight: FontWeight.w700)),
              Text(usuario.correo,
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.5), fontSize: 12)),
              Text('Rol: ${usuario.rol.nombre}',
                  style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.5), fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 10),
          Text('El usuario perderá acceso al sistema. Esta acción puede revertirse.',
              style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.45), fontSize: 12)),
        ]),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(ctx, false),
        child: Text('Cancelar',
            style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.5),
                fontWeight: FontWeight.w600)),
      ),
      ElevatedButton.icon(
        icon: const Icon(Icons.block_rounded, size: 14),
        label: Text('Deshabilitar',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700, fontSize: 13)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEF4444),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        onPressed: () => Navigator.pop(ctx, true),
      ),
    ],
  );
}

// ══════════════════════════════════════════════════════════════════
// PANTALLA DE DETALLE DE USUARIO
// ══════════════════════════════════════════════════════════════════
class DetalleUsuarioScreen extends StatelessWidget {
  final UsuarioModel usuario;
  final VoidCallback? onDeshabilitar;
  final VoidCallback? onHabilitar;
  const DetalleUsuarioScreen({
    super.key,
    required this.usuario,
    this.onDeshabilitar,
    this.onHabilitar,
  });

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
        title: Text('Detalle de Usuario',
            style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          _buildAvatarGrande(),
          const SizedBox(height: 24),
          _buildSeccion('Información Personal', Icons.person_outline_rounded, [
            _fila('Nombre completo', usuario.nombreCompleto),
            _fila('Correo electrónico', usuario.correo),
            _fila('Teléfono', usuario.telefono),
            _fila('Fecha de registro', _fmtCompleta(usuario.fechaRegistro)),
          ]),
          const SizedBox(height: 16),
          _buildSeccion('Información de Cuenta', Icons.account_circle_outlined, [
            _fila('Rol', usuario.rol.nombre,
                colorVal: _getColorRol(usuario.rol.nombre)),
            _fila('Estado', usuario.estado ? 'Activo' : 'Inactivo',
                colorVal: usuario.estado
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444)),
            _fila('ID de usuario', '#${usuario.idUsuario}'),
          ]),
          const SizedBox(height: 16),
          _buildSeccion('Ubicación', Icons.location_on_outlined, [
            _fila('Zona/Distrito', usuario.zona.nombre),
          ]),
          const SizedBox(height: 24),
          if (usuario.estado)
            _botonAccion('Deshabilitar Usuario', Icons.block_rounded,
                const Color(0xFFEF4444), () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 100),
                          () => onDeshabilitar?.call());
                })
          else
            _botonAccion('Habilitar Usuario',
                Icons.check_circle_outline_rounded,
                const Color(0xFF10B981), () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 100),
                          () => onHabilitar?.call());
                }),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _buildAvatarGrande() {
    final c = _getColorRol(usuario.rol.nombre);
    return Container(
      width: 110, height: 110,
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [c, c.withOpacity(0.6)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: c.withOpacity(0.4),
            blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Center(
        child: Text(
          usuario.avatar.isNotEmpty ? usuario.avatar : '?',
          style: GoogleFonts.poppins(fontSize: 44,
              fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildSeccion(String titulo, IconData icono, List<Widget> children) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF9333EA).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icono, color: const Color(0xFF9333EA), size: 20),
              ),
              const SizedBox(width: 12),
              Text(titulo,
                  style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ]),
          ),
          const Divider(height: 1, color: Colors.white24),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: children),
          ),
        ]),
      );

  Widget _fila(String label, String valor, {Color? colorVal}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: Colors.white.withOpacity(0.5))),
          ),
          Expanded(
            child: Text(valor,
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w600,
                    color: colorVal ?? Colors.white)),
          ),
        ]),
      );

  Widget _botonAccion(String label, IconData icon, Color color,
      VoidCallback onPressed) =>
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          label: Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 14, fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(
            backgroundColor: color.withOpacity(0.15),
            foregroundColor: color,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: color.withOpacity(0.4))),
          ),
        ),
      );

  String _fmtCompleta(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/'
          '${d.month.toString().padLeft(2,'0')}/'
          '${d.year}  ·  '
          '${d.hour.toString().padLeft(2,'0')}:'
          '${d.minute.toString().padLeft(2,'0')}';

  Color _getColorRol(String rol) {
    switch (rol) {
      case 'ADMIN':         return const Color(0xFF9333EA);
      case 'MUNICIPALIDAD': return const Color(0xFF0EA5E9);
      case 'USUARIO':       return const Color(0xFF10B981);
      default:              return const Color(0xFFF59E0B);
    }
  }
}