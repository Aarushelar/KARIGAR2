import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Default project credentials for KARIGAR Civil Construction Site Manager
  // Replace these with your actual Supabase Project URL and anon public key from supabase.com
  static String supabaseUrl = 'https://karigar-project.supabase.co';
  static String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImthcmlnYXItcHJvamVjdCIsInJvbGUiOiJub25lIiwiaWF0IjoxNzEyOTAwMDAwLCJleHAiOjIwMjg0NzYwMDB9.dummy_anon_key_for_karigar_app';

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('karigar-project.supabase.co');

  static SupabaseClient? get client {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Initialize Supabase Flutter SDK safely
  static Future<void> initialize({String? customUrl, String? customKey}) async {
    if (customUrl != null && customUrl.isNotEmpty) supabaseUrl = customUrl;
    if (customKey != null && customKey.isNotEmpty) supabaseAnonKey = customKey;

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
        debug: kDebugMode,
        realtimeClientOptions: const RealtimeClientOptions(
          eventsPerSecond: 10,
        ),
      );
      _initialized = true;
      debugPrint('[SupabaseConfig] Supabase initialized successfully: $supabaseUrl');
    } catch (e) {
      debugPrint('[SupabaseConfig] Supabase initialization notice: $e');
      // If client already initialized or credentials offline, mark initialized if client exists
      try {
        Supabase.instance.client;
        _initialized = true;
      } catch (_) {}
    }
  }
}
