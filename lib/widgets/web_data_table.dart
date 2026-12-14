import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Widget reutilizable de DataTable responsive para Flutter Web.
///
/// Proporciona:
/// - Búsqueda por texto (filtra las filas por cualquier columna).
/// - Paginación con tamaño de página configurable.
/// - Layout web (tabla) y móvil (tarjetas).
class WebDataTable<T> extends StatefulWidget {
  final List<T> data;
  final List<DataColumnModel<T>> columns;
  final Widget Function(T item) mobileCard;
  final int pageSize;
  final String searchHint;
  final String emptyMessage;

  const WebDataTable({
    super.key,
    required this.data,
    required this.columns,
    required this.mobileCard,
    this.pageSize = 8,
    this.searchHint = 'Buscar...',
    this.emptyMessage = 'No hay registros para mostrar',
  });

  @override
  State<WebDataTable<T>> createState() => _WebDataTableState<T>();
}

class _WebDataTableState<T> extends State<WebDataTable<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _busqueda = '';
  int _paginaActual = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _totalPaginas {
    final filtrados = _filtrar(widget.data).length;
    if (filtrados == 0) return 1;
    return (filtrados / widget.pageSize).ceil();
  }

  List<T> _filtrar(List<T> items) {
    if (_busqueda.isEmpty) return items;
    final bus = _busqueda.toLowerCase();
    return items.where((item) {
      return widget.columns.any((col) {
        final value = col.value(item);
        return value != null && value.toLowerCase().contains(bus);
      });
    }).toList();
  }

  List<T> get _paginar {
    final filtrados = _filtrar(widget.data);
    final start = _paginaActual * widget.pageSize;
    if (start >= filtrados.length) return [];
    final end = (start + widget.pageSize).clamp(0, filtrados.length);
    return filtrados.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final esWeb = MediaQuery.of(context).size.width >= 800;
    final filtrados = _filtrar(widget.data);
    final paginaItems = _paginar;

    return Column(
      children: [
        // ── Barra de búsqueda ─────────────────────────────
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() {
              _busqueda = v.trim();
              _paginaActual = 0;
            }),
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: widget.searchHint,
              hintStyle: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              ),
              prefixIcon: Icon(Icons.search_rounded,
                  color: Colors.white.withOpacity(0.4), size: 20),
              suffixIcon: _busqueda.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: Colors.white.withOpacity(0.4),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {
                          _busqueda = '';
                          _paginaActual = 0;
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF9333EA), width: 1.5),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),

        // ── Contenido ──────────────────────────────────────
        if (filtrados.isEmpty)
          Container(
            padding: const EdgeInsets.all(40),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_rounded,
                    size: 40, color: Colors.white.withOpacity(0.2)),
                const SizedBox(height: 12),
                Text(
                  widget.emptyMessage,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        else if (esWeb)
          _buildTablaWeb(paginaItems)
        else
          _buildListaMovil(paginaItems),

        // ── Paginación ─────────────────────────────────────
        if (filtrados.isNotEmpty && _totalPaginas > 1)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 22),
                  color: _paginaActual > 0
                      ? Colors.white
                      : Colors.white.withOpacity(0.2),
                  onPressed: _paginaActual > 0
                      ? () => setState(() => _paginaActual--)
                      : null,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: Text(
                    'Página ${_paginaActual + 1} de $_totalPaginas',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 22),
                  color: _paginaActual < _totalPaginas - 1
                      ? Colors.white
                      : Colors.white.withOpacity(0.2),
                  onPressed: _paginaActual < _totalPaginas - 1
                      ? () => setState(() => _paginaActual++)
                      : null,
                ),
                const SizedBox(width: 8),
                Text(
                  '${filtrados.length} registros',
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTablaWeb(List<T> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(
            Colors.white.withOpacity(0.05),
          ),
          dataRowColor: WidgetStatePropertyAll(Colors.transparent),
          columnSpacing: 24,
          horizontalMargin: 16,
          headingTextStyle: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          dataTextStyle: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12.5,
          ),
          columns: widget.columns
              .map((c) => DataColumn(
                    label: Text(c.title),
                    onSort: c.onSort == null
                        ? null
                        : (i, asc) => c.onSort!(asc),
                  ))
              .toList(),
          rows: items
              .map((item) => DataRow(
                    cells: widget.columns
                        .map((col) => DataCell(col.builder(item)))
                        .toList(),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildListaMovil(List<T> items) {
    return Column(
      children: items.map((item) => widget.mobileCard(item)).toList(),
    );
  }
}

/// Define una columna para [WebDataTable].
class DataColumnModel<T> {
  final String title;
  final String Function(T) value;
  final Widget Function(T) builder;
  final void Function(bool)? onSort;

  const DataColumnModel({
    required this.title,
    required this.value,
    required this.builder,
    this.onSort,
  });
}