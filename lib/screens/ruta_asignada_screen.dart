import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RutaAsignadaScreen extends StatelessWidget {
  const RutaAsignadaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.white.withOpacity(0.05),
        elevation: 0,
        title: Text('Ruta asignada',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 16)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.route_outlined, color: Colors.white.withOpacity(0.3), size: 60),
            const SizedBox(height: 16),
            Text('Ruta asignada',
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