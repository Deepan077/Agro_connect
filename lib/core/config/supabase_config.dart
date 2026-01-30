import 'package:supabase_flutter/supabase_flutter.dart';

/// Helper to get the Supabase client instance
final supabase = Supabase.instance.client;

/// Supabase configuration constants
class SupabaseConfig {
  static const String url = 'https://nptnisllrrylrfoboyuw.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE';
}
