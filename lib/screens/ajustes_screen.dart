import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

// ══════════════════════════════════════════════════════════════════
// AJUSTES — preferencias de la app (persistidas con SharedPreferences)
// ══════════════════════════════════════════════════════════════════
class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  // ── Claves SharedPreferences ─────────────────────────────────
  static const String _keyPush = 'ajustes_push';
  static const String _keyEmail = 'ajustes_email';
  static const String _keySonido = 'ajustes_sonido';
  static const String _keyTamanoTexto = 'ajustes_tamano_texto';
  static const String _keyIdioma = 'ajustes_idioma';

  // ── Estado en memoria ────────────────────────────────────────
  bool _notificacionesPush = true;
  bool _notificacionesEmail = false;
  bool _sonido = true;
  double _tamanoTexto = 1.0;
  String _idioma = 'Español';

  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
  }

  /// Carga todas las preferencias desde SharedPreferences.
  Future<void> _cargarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _notificacionesPush = prefs.getBool(_keyPush) ?? true;
      _notificacionesEmail = prefs.getBool(_keyEmail) ?? false;
      _sonido = prefs.getBool(_keySonido) ?? true;
      _tamanoTexto = prefs.getDouble(_keyTamanoTexto) ?? 1.0;
      _idioma = prefs.getString(_keyIdioma) ?? 'Español';
    });
  }

  // ── Helpers de guardado ───────────────────────────────────────

  Future<void> _setPush(bool v) async {
    setState(() => _notificacionesPush = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPush, v);
  }

  Future<void> _setEmail(bool v) async {
    setState(() => _notificacionesEmail = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEmail, v);
  }

  Future<void> _setSonido(bool v) async {
    setState(() => _sonido = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySonido, v);
  }

  Future<void> _setTamanoTexto(double v) async {
    setState(() => _tamanoTexto = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyTamanoTexto, v);
  }

  Future<void> _setIdioma(String v) async {
    setState(() => _idioma = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyIdioma, v);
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

  Future<void> _elegirIdioma() async {
    final elegido = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF12122A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['Español', 'Quechua', 'English']
              .map((idioma) => ListTile(
            title: Text(idioma, style: GoogleFonts.poppins(color: Colors.white)),
            trailing: idioma == _idioma
                ? const Icon(Icons.check_rounded, color: Color(0xFF9333EA))
                : null,
            onTap: () => Navigator.pop(context, idioma),
          ))
              .toList(),
        ),
      ),
    );
    if (elegido != null) {
      await _setIdioma(elegido);
    }
  }

  Future<void> _confirmarCerrarSesion() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('¿Cerrar sesión?', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
        content: Text('Tendrás que iniciar sesión nuevamente.',
            style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar', style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B21A8)),
            child: Text('Salir', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Ajustes',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _seccion('Notificaciones', [
            _switchTile('Notificaciones push', 'Alertas de rutas y reportes', _notificacionesPush, (v) => _setPush(v)),
            _switchTile('Notificaciones por correo', 'Resumen semanal por email', _notificacionesEmail, (v) => _setEmail(v)),
            _switchTile('Sonido', 'Reproducir sonido en alertas', _sonido, (v) => _setSonido(v)),
          ]),
          const SizedBox(height: 16),
          _seccion('Apariencia', [
            _accionTile(Icons.text_fields_rounded, 'Tamaño de texto',
                '${(_tamanoTexto * 100).toStringAsFixed(0)}%', null),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Slider(
                value: _tamanoTexto,
                min: 0.85,
                max: 1.3,
                divisions: 9,
                activeColor: const Color(0xFF9333EA),
                inactiveColor: Colors.white.withOpacity(0.1),
                label: '${(_tamanoTexto * 100).toStringAsFixed(0)}%',
                onChanged: _setTamanoTexto,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _seccion('General', [
            _accionTile(Icons.language_rounded, 'Idioma', _idioma, _elegirIdioma),
            _accionTile(Icons.info_outline_rounded, 'Versión de la app', 'v1.0.0', null),
          ]),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _confirmarCerrarSesion,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFEF4444)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 18),
              label: Text('Cerrar sesión',
                  style: GoogleFonts.poppins(color: const Color(0xFFEF4444), fontWeight: FontWeight.w600)),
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
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF9333EA),
        ),
      ],
    ),
  );

  Widget _accionTile(IconData icono, String titulo, String valor, VoidCallback? onTap) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icono, color: Colors.white.withOpacity(0.4), size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13))),
          Text(valor, style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4), fontSize: 12)),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.25), size: 16),
          ],
        ],
      ),
    ),
  );
}