import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FinalizarRutaScreen extends StatelessWidget {
  const FinalizarRutaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Finalizar ruta',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.stop_circle_rounded, color: Colors.white.withOpacity(0.3), size: 60),
            const SizedBox(height: 16),
            Text('Finalizar ruta',
                style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Próximamente',
                style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.3), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}