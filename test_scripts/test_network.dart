import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('=== NETWORK CONNECTIVITY TEST ===');

  // Test basic internet connectivity
  try {
    print('Testing basic internet connectivity...');
    final result = await InternetAddress.lookup('google.com');
    if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
      print('✅ Basic internet connectivity: OK');
    }
  } catch (e) {
    print('❌ Basic internet connectivity failed: $e');
  }

  // Test DNS resolution for Supabase
  try {
    print('Testing DNS resolution for Supabase...');
    final result = await InternetAddress.lookup(
      'nptnisllrrylrfoboyuw.supabase.co',
    );
    if (result.isNotEmpty) {
      print('✅ Supabase DNS resolution: OK (${result[0].address})');
    }
  } catch (e) {
    print('❌ Supabase DNS resolution failed: $e');
  }

  // Initialize Supabase
  try {
    print('Initializing Supabase...');
    await Supabase.initialize(
      url: 'https://nptnisllrrylrfoboyuw.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
    );
    print('✅ Supabase initialization: OK');

    // Test simple query
    print('Testing Supabase query...');
    final client = Supabase.instance.client;
    final response = await client.from('users').select('id').limit(1);
    print('✅ Supabase query successful: ${response.length} results');
  } catch (e) {
    print('❌ Supabase test failed: $e');
    print('Error type: ${e.runtimeType}');
    if (e is SocketException) {
      print('Socket error details: ${e.message}');
      print('OS Error: ${e.osError}');
    }
  }

  print('=== TEST COMPLETE ===');
}
