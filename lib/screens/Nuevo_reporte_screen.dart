// lib/screens/nuevo_reporte_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../services/reporte_service.dart';
import '../models/user_models.dart';
import '../models/zona_model.dart';
import 'location_picker_screen.dart';

typedef UserModel = PerfilUsuarioModel;

// Ubicación por defecto (Cusco - Plaza de Armas)
const double _kLatDefault = -13.5183;
const double _kLngDefault = -71.9781;
const String _kAddressDefault = 'Ubicación no especificada';

class NuevoReporteScreen extends StatefulWidget {
  final UserModel usuario;
  final double? latitude;
  final double? longitude;
  final String? address;
  final String? distritoInicial;

  const NuevoReporteScreen({
    super.key,
    required this.usuario,
    this.latitude,
    this.longitude,
    this.address,
    this.distritoInicial,
  });

  @override
  State<NuevoReporteScreen> createState() => _NuevoReporteScreenState();
}

class _NuevoReporteScreenState extends State<NuevoReporteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _direccionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final ReporteService _reporteService = ReporteService();

  // Campo "Tipo de reporte" (venía del primer archivo)
  String _tipoReporte = 'Basura acumulada';
  final List<String> _tiposReporte = [
    'Basura acumulada',
    'Contenedor lleno',
    'Mal olor',
    'Recolección no realizada',
    'Otro',
  ];

  File? _imagenSeleccionada;
  bool _enviando = false;

  // Zona seleccionada (distrito)
  List<ZonaModel> _zonas = [];
  ZonaModel? _zonaSeleccionada;
  bool _cargandoZonas = true;

  // Ubicación seleccionada manualmente desde el mapa
  double? _latitudSeleccionada;
  double? _longitudSeleccionada;

  bool get _ubicacionSeleccionada =>
      _latitudSeleccionada != null && _longitudSeleccionada != null;

  double get _lat => _latitudSeleccionada ?? widget.latitude ?? _kLatDefault;
  double get _lng => _longitudSeleccionada ?? widget.longitude ?? _kLngDefault;
  String get _address => widget.address ?? _kAddressDefault;
  bool get _tieneUbicacionPrecisa =>
      _ubicacionSeleccionada || (widget.latitude != null && widget.longitude != null);

  @override
  void initState() {
    super.initState();
    _cargarZonas();
  }

  Future<void> _cargarZonas() async {
    final (zonas, error) = await _reporteService.obtenerZonas();
    if (!mounted) return;
    setState(() {
      _zonas = zonas ?? [];
      _cargandoZonas = false;
      if (_zonaSeleccionada != null &&
          !_zonas.any((z) => z.idZona == _zonaSeleccionada!.idZona)) {
        _zonaSeleccionada = null;
      }
    });
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _direccionController.dispose();
    super.dispose();
  }

  Future<void> _abrirSelectorMapa() async {
    final ubicacionInicial = _ubicacionSeleccionada ? LatLng(_lat, _lng) : null;

    final resultado = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          ubicacionInicial: ubicacionInicial,
        ),
      ),
    );

    if (resultado != null && mounted) {
      setState(() {
        _latitudSeleccionada = resultado.latitude;
        _longitudSeleccionada = resultado.longitude;
      });
      _mostrarMensaje('Ubicación seleccionada correctamente.', esError: false);
    }
  }

  Future<void> _seleccionarImagen(ImageSource source) async {
    try {
      final XFile? imagen = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (imagen != null && mounted) {
        setState(() => _imagenSeleccionada = File(imagen.path));
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje('No se pudo acceder a la cámara/galería', esError: true);
    }
  }

  void _mostrarOpcionesImagen() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded, color: Color(0xFF9333EA)),
              title: Text('Tomar foto', style: GoogleFonts.poppins(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _seleccionarImagen(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF9333EA)),
              title: Text('Elegir de galería', style: GoogleFonts.poppins(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _seleccionarImagen(ImageSource.gallery);
              },
            ),
            if (_imagenSeleccionada != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                title: Text('Quitar foto',
                    style: GoogleFonts.poppins(color: const Color(0xFFEF4444))),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _imagenSeleccionada = null);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _mostrarMensaje(String mensaje, {required bool esError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
        backgroundColor: esError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _enviarReporte() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imagenSeleccionada == null) {
      _mostrarMensaje('Debes adjuntar una fotografía como evidencia.', esError: true);
      return;
    }
    if (_zonaSeleccionada == null) {
      _mostrarMensaje('Debes seleccionar un distrito.', esError: true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);

    try {
      // Prefijamos el tipo de reporte al título para no tener que
      // tocar la firma de ReporteService.crearReporte()
      final tituloBase = _tituloController.text.trim();
      final tituloFinal = tituloBase.isEmpty
          ? _tipoReporte
          : '[$_tipoReporte] $tituloBase';

      // Si el usuario escribió una dirección manual, la añadimos
      // a la descripción para no perder ese dato.
      final direccionManual = _direccionController.text.trim();
      final descripcionFinal = direccionManual.isEmpty
          ? _descripcionController.text.trim()
          : '${_descripcionController.text.trim()}\n\nDirección de referencia: $direccionManual';

      final (reporte, error) = await _reporteService.crearReporte(
        titulo: tituloFinal,
        descripcion: descripcionFinal,
        latitud: _lat,
        longitud: _lng,
        fotoUrl: null,
        idZona: _zonaSeleccionada!.idZona,
      );

      if (!mounted) return;

      if (error != null) {
        _mostrarMensaje(error, esError: true);
      } else if (reporte != null) {
        _mostrarMensaje('Reporte registrado correctamente.', esError: false);
        Navigator.pop(context, true);
      } else {
        _mostrarMensaje('No se recibió información del reporte', esError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo enviar el reporte. Verifica que el backend esté activo: $e',
        esError: true,
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Reportar mal trabajo',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildUbicacionCard(),
            const SizedBox(height: 22),
            _buildTipoReporteField(),
            const SizedBox(height: 18),
            _buildTituloField(),
            const SizedBox(height: 18),
            _buildDireccionField(),
            const SizedBox(height: 18),
            _buildDescripcionField(),
            const SizedBox(height: 18),
            _buildZonaField(),
            const SizedBox(height: 18),
            _buildCoordenadasCard(),
            const SizedBox(height: 20),
            _buildFotoSection(),
            const SizedBox(height: 32),
            _buildSubmitButton(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildUbicacionCard() {
    final color = _ubicacionSeleccionada
        ? const Color(0xFF10B981)
        : _tieneUbicacionPrecisa
        ? const Color(0xFF10B981)
        : const Color(0xFFF59E0B);

    return GestureDetector(
      onTap: _abrirSelectorMapa,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.location_on_rounded, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ubicación del incidente',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.white.withOpacity(0.5)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _ubicacionSeleccionada
                        ? 'Lat: ${_lat.toStringAsFixed(6)} · Lng: ${_lng.toStringAsFixed(6)}'
                        : _address,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_ubicacionSeleccionada)
                    Text(
                      'Toca para cambiar ubicación',
                      style: GoogleFonts.poppins(fontSize: 10, color: color.withOpacity(0.7)),
                    )
                  else ...[
                    const SizedBox(height: 2),
                    Text(
                      'Toca para seleccionar en el mapa',
                      style: GoogleFonts.poppins(fontSize: 10, color: Colors.white.withOpacity(0.4)),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  // Dropdown "Tipo de reporte" tomado del primer archivo
  Widget _buildTipoReporteField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tipo de reporte',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _tipoReporte,
              isExpanded: true,
              dropdownColor: const Color(0xFF1A1A2E),
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
              items: _tiposReporte.map((String tipo) {
                return DropdownMenuItem<String>(
                  value: tipo,
                  child: Text(tipo),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _tipoReporte = value!;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTituloField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Título (opcional)',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _tituloController,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          decoration: _inputDecoration('Ej: Contenedor rebalsado'),
        ),
      ],
    );
  }

  // Campo "Dirección" tomado del primer archivo (queda como referencia
  // manual, la ubicación real que se envía sigue siendo lat/lng del mapa)
  Widget _buildDireccionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dirección de referencia (opcional)',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _direccionController,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          decoration: _inputDecoration('Ej: Av. Perú 123, Cusco'),
        ),
      ],
    );
  }

  Widget _buildDescripcionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Descripción del incidente *',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        TextFormField(
          controller: _descripcionController,
          maxLines: 5,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          decoration: _inputDecoration('Describe qué mal trabajo observaste en la vía pública...'),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'La descripción es obligatoria';
            if (v.trim().length < 10) return 'Mínimo 10 caracteres';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildZonaField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Distrito *',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        _cargandoZonas
            ? const LinearProgressIndicator(color: Color(0xFF9333EA), minHeight: 2)
            : DropdownButtonFormField<ZonaModel>(
          value: _zonaSeleccionada,
          dropdownColor: const Color(0xFF1A1A2E),
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          decoration: _inputDecoration('Selecciona el distrito'),
          items: _zonas
              .map((z) => DropdownMenuItem(value: z, child: Text(z.nombre)))
              .toList(),
          onChanged: (v) => setState(() => _zonaSeleccionada = v),
          validator: (v) => v == null ? 'Selecciona un distrito' : null,
        ),
      ],
    );
  }

  Widget _buildCoordenadasCard() {
    final color = _ubicacionSeleccionada
        ? const Color(0xFF10B981)
        : Colors.white.withOpacity(0.5);

    return GestureDetector(
      onTap: _abrirSelectorMapa,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _ubicacionSeleccionada
              ? const Color(0xFF10B981).withOpacity(0.1)
              : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _ubicacionSeleccionada
                ? const Color(0xFF10B981).withOpacity(0.3)
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Row(
          children: [
            Icon(
              _ubicacionSeleccionada
                  ? Icons.check_circle_rounded
                  : Icons.my_location_rounded,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Lat: ${_lat.toStringAsFixed(6)} · Lng: ${_lng.toStringAsFixed(6)}',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: _ubicacionSeleccionada
                      ? const Color(0xFF10B981)
                      : Colors.white.withOpacity(0.7),
                ),
              ),
            ),
            Icon(Icons.map_rounded, color: color, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildFotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Evidencia fotográfica *',
            style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _mostrarOpcionesImagen,
          child: Container(
            height: 170,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _imagenSeleccionada == null
                    ? Colors.white.withOpacity(0.12)
                    : const Color(0xFF9333EA).withOpacity(0.5),
              ),
            ),
            child: _imagenSeleccionada != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(_imagenSeleccionada!, fit: BoxFit.cover),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            )
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_rounded, color: Colors.white.withOpacity(0.3), size: 32),
                const SizedBox(height: 8),
                Text(
                  'Toca para adjuntar una foto',
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white.withOpacity(0.4)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _enviando ? null : _enviarReporte,
        icon: _enviando
            ? const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        )
            : const Icon(Icons.send_rounded, size: 18),
        label: Text(_enviando ? 'Enviando...' : 'Enviar reporte'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF9333EA),
          disabledBackgroundColor: const Color(0xFF9333EA).withOpacity(0.4),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.3), fontSize: 13),
      filled: true,
      fillColor: Colors.white.withOpacity(0.05),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF9333EA), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
      ),
    );
  }
}