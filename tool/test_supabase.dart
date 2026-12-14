import 'package:supabase/supabase.dart';

// Script de consola para verificar conexión a Supabase usando la anon key.
// Ejecutar desde la raíz del proyecto con: dart run tool/test_supabase.dart

Future<void> main() async {
  const url = String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  final client = SupabaseClient(url, anonKey);

  try {
    print('Intentando consultar tabla "users" (si no existe, recibirá un error pero se probará conexión)...');
    final data = await client.from('users').select().limit(1);
    print('Data: $data');
  } catch (e) {
    print('Excepción al consultar Supabase: $e');
  }
}