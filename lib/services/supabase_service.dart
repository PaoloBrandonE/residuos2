import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/exceptions.dart';

class SupabaseService {
  static const String _supabaseUrl =
      String.fromEnvironment('SUPABASE_URL');
  static const String _anonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static Future<void> init() async {
    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        anonKey: _anonKey,
        debug: false,
      );
    } catch (e) {
      throw ExceptionHandler.handle(e, 'SupabaseService.init');
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
}