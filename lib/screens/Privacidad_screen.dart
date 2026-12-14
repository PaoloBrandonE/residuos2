import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

// ══════════════════════════════════════════════════════════════════
// PRIVACIDAD Y DATOS
// Switches de visibilidad → persistidos localmente (SharedPreferences)
// ya que perfil_usuario no tiene columnas para ello.
// Eliminar cuenta y exportar datos → llamadas reales al backend.
// ══════════════════════════════════════════════════════════════════
class PrivacidadScreen extends StatefulWidget {
  const PrivacidadScreen({super.key});

  @override
  State<PrivacidadScreen> createState() => _PrivacidadScreenState();
}

class _PrivacidadScreenState extends State<PrivacidadScreen> {
  // ── Claves SharedPreferences ─────────────────────────────────
  static const String _keyCompartirUbicacion = 'priv_compartir_ubicacion';
  static const String _keyPerfilVisible = 'priv_perfil_visible';
  static const String _keyEmailsPromocionales = 'priv_emails_promo';

  bool _compartirUbicacion = true;
  bool _perfilVisible = true;
  bool _emailsPromocionales = false;
  bool _procesando = false;
  bool _exportando = false;

  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
  }

  Future<void> _cargarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _compartirUbicacion = prefs.getBool(_keyCompartirUbicacion) ?? true;
      _perfilVisible = prefs.getBool(_keyPerfilVisible) ?? true;
      _emailsPromocionales = prefs.getBool(_keyEmailsPromocionales) ?? false;
    });
  }

  Future<void> _setCompartirUbicacion(bool v) async {
    setState(() => _compartirUbicacion = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyCompartirUbicacion, v);
  }

  Future<void> _setPerfilVisible(bool v) async {
    setState(() => _perfilVisible = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPerfilVisible, v);
  }

  Future<void> _setEmailsPromocionales(bool v) async {
    setState(() => _emailsPromocionales = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEmailsPromocionales, v);
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  /// Exporta los datos del usuario desde GET /api/auth/me/export
  Future<void> _descargarDatos() async {
    setState(() => _exportando = true);

    final (data, error) = await _authService.exportarDatos();

    if (!mounted) return;
    setState(() => _exportando = false);

    if (error != null) {
      _snack('❌ $error', const Color(0xFFDC2626));
      return;
    }

    // Mostrar resumen de lo exportado
    final cuenta = data?['cuenta'] as Map<String, dynamic>?;
    final reportes = data?['reportes'] as List? ?? [];
    final notificaciones = data?['notificaciones'] as List? ?? [];
    final dispositivos = data?['dispositivos'] as List? ?? [];

    _snack(
      '📦 Datos exportados: ${reportes.length} reportes, '
      '${notificaciones.length} notificaciones, '
      '${dispositivos.length} dispositivos. '
      'Correo: ${cuenta?['email'] ?? 'N/A'}',
      const Color(0xFF0EA5E9),
    );
  }

  /// Elimina la cuenta del usuario vía DELETE /api/auth/me
  Future<void> _confirmarEliminarCuenta() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Eliminar cuenta', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
        content: Text(
          'Esta acción es permanente. Se eliminarán tus datos, reportes y ubicación de vivienda registrada. ¿Deseas continuar?',
          style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar', style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            child: Text('Eliminar', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmado != true) return;

    setState(() => _procesando = true);
    try {
      final error = await _authService.eliminarCuenta();

      if (!mounted) return;

      if (error != null) {
        setState(() => _procesando = false);
        _snack('❌ $error', const Color(0xFFDC2626));
        return;
      }

      // Cuenta eliminada exitosamente → logout local y redirigir al login
      await _authService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _snack('❌ No se pudo eliminar la cuenta: $e', const Color(0xFFDC2626));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Privacidad y datos',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _seccion('Visibilidad', [
            _switchTile('Compartir mi ubicación', 'Usada para mostrar tu vivienda en el mapa municipal',
                _compartirUbicacion, (v) => _setCompartirUbicacion(v)),
            _switchTile('Perfil visible para otros usuarios', 'Otros ciudadanos podrán ver tu nombre y rol',
                _perfilVisible, (v) => _setPerfilVisible(v)),
            _switchTile('Recibir correos promocionales', 'Novedades y campañas de la municipalidad',
                _emailsPromocionales, (v) => _setEmailsPromocionales(v)),
          ]),
          const SizedBox(height: 16),
          _seccion('Mis datos', [
            _accionTile(
              Icons.download_rounded,
              'Descargar mis datos',
              const Color(0xFF0EA5E9),
              _exportando || _procesando ? null : _descargarDatos,
              cargando: _exportando,
            ),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withOpacity(0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFDC2626).withOpacity(0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Zona de riesgo', style: GoogleFonts.poppins(
                    color: const Color(0xFFEF4444), fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Eliminar tu cuenta borrará todos tus datos de forma permanente.',
                    style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.45), fontSize: 11)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _procesando ? null : _confirmarEliminarCuenta,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _procesando
                        ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(color: Color(0xFFEF4444), strokeWidth: 2))
                        : const Icon(Icons.delete_forever_rounded, color: Color(0xFFEF4444), size: 18),
                    label: Text('Eliminar cuenta',
                        style: GoogleFonts.poppins(color: const Color(0xFFEF4444), fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _seccion(String titulo, List<Widget> children) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.04),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );

  Widget _switchTile(String titulo, String sub, bool value, ValueChanged<bool> onChanged) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              Text(sub, style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4), fontSize: 11)),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF10B981)),
      ],
    ),
  );

  Widget _accionTile(IconData icono, String titulo, Color color, VoidCallback? onTap, {bool cargando = false}) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icono, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13))),
          if (cargando)
            const SizedBox(width: 14, height: 14,
                child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2))
          else
            Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.25), size: 16),
        ],
      ),
    ),
  );
}