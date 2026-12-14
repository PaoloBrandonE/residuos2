import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';

// ══════════════════════════════════════════════════════════════════
// PANTALLA COMPLETA — CAMBIAR CONTRASEÑA
// Ruta independiente. Devuelve `true` por Navigator.pop si el cambio
// fue exitoso, para que la pantalla anterior pueda reaccionar si quiere.
// ══════════════════════════════════════════════════════════════════
class CambiarPasswordScreen extends StatefulWidget {
  const CambiarPasswordScreen({super.key});

  @override
  State<CambiarPasswordScreen> createState() => _CambiarPasswordScreenState();
}

class _CambiarPasswordScreenState extends State<CambiarPasswordScreen> {
  final _authService = AuthService();

  final _passActualCtrl = TextEditingController();
  final _passNuevaCtrl = TextEditingController();
  final _passConfCtrl = TextEditingController();

  bool _verActual = false;
  bool _verNueva = false;
  bool _verConf = false;
  bool _guardando = false;

  static const Color _fondo = Color(0xFF0D0D1A);
  static const Color _azul = Color(0xFF0EA5E9);

  @override
  void dispose() {
    _passActualCtrl.dispose();
    _passNuevaCtrl.dispose();
    _passConfCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _actualizar() async {
    final actual = _passActualCtrl.text.trim();
    final nueva = _passNuevaCtrl.text.trim();
    final confirma = _passConfCtrl.text.trim();

    if (actual.isEmpty || nueva.isEmpty || confirma.isEmpty) {
      _snack('⚠️ Completa todos los campos', const Color(0xFFF59E0B));
      return;
    }
    if (nueva.length < 6) {
      _snack('⚠️ Mínimo 6 caracteres', const Color(0xFFF59E0B));
      return;
    }
    if (nueva != confirma) {
      _snack('❌ Las contraseñas no coinciden', const Color(0xFFEF4444));
      return;
    }

    setState(() => _guardando = true);

    // OJO: en tu AuthService real, cambiarPassword() NO lanza excepción.
    // Devuelve un String? -> null si fue exitoso, o el mensaje de error si algo falló.
    final String? error = await _authService.cambiarPassword(
      passwordActual: actual,
      passwordNueva: nueva,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _guardando = false);
      _snack('❌ $error', const Color(0xFFEF4444));
      return;
    }

    _snack('✅ Contraseña actualizada', const Color(0xFF10B981));
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Cambiar Contraseña',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seguridad de la cuenta',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Ingresa tu contraseña actual y define una nueva.',
                style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 13),
              ),
              const SizedBox(height: 28),
              _campo(
                'Contraseña actual',
                _passActualCtrl,
                _verActual,
                    () => setState(() => _verActual = !_verActual),
              ),
              const SizedBox(height: 16),
              _campo(
                'Nueva contraseña',
                _passNuevaCtrl,
                _verNueva,
                    () => setState(() => _verNueva = !_verNueva),
              ),
              const SizedBox(height: 16),
              _campo(
                'Confirmar nueva contraseña',
                _passConfCtrl,
                _verConf,
                    () => setState(() => _verConf = !_verConf),
              ),
              const SizedBox(height: 36),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: _guardando ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withOpacity(0.2)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(
                          'Cancelar',
                          style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _guardando ? null : _actualizar,
                        icon: _guardando
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                            : const Icon(Icons.save_rounded, size: 20),
                        label: Text(
                          _guardando ? 'Guardando...' : 'Actualizar',
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _azul,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _campo(String hint, TextEditingController ctrl, bool verTexto, VoidCallback onToggle) {
    return TextField(
      controller: ctrl,
      obscureText: !verTexto,
      keyboardType: TextInputType.visiblePassword,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.3), fontSize: 14),
        prefixIcon: Icon(Icons.lock_outline_rounded, color: Colors.white.withOpacity(0.4), size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            verTexto ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            color: Colors.white.withOpacity(0.4),
            size: 20,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _azul),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      ),
    );
  }
}