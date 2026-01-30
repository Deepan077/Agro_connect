import 'package:flutter_test/flutter_test.dart';
import 'package:agro_connect/core/config/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    // Initialize Supabase for testing
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  });

  test('Supabase client initialization test', () async {
    // Test if supabase client is properly initialized
    expect(supabase, isNotNull);
    expect(Supabase.instance.client, isNotNull);

    print('✅ Supabase client initialized successfully');
  });

  test('Supabase database connection test', () async {
    try {
      // Try to fetch from users table to test connection
      final response = await supabase.from('users').select('id, name').limit(1);

      expect(response, isNotNull);
      expect(response, isA<List>());
      print('✅ Database connection successful');
      print('📊 Users table accessible: ${response.length} records found');
    } catch (error) {
      print('❌ Database connection failed: $error');
      fail('Supabase database connection failed: $error');
    }
  });

  test('Supabase interactions table test', () async {
    try {
      // Try to fetch from interactions table
      final response = await supabase
          .from('interactions')
          .select('id, message, sender_id')
          .limit(5);

      expect(response, isNotNull);
      expect(response, isA<List>());
      print('✅ Interactions table connection successful');
      print('💬 Found ${response.length} interactions in database');

      if (response.isNotEmpty) {
        print('📝 Sample message: "${response.first['message']}"');
      }
    } catch (error) {
      print('❌ Interactions table connection failed: $error');
      fail('Supabase interactions table connection failed: $error');
    }
  });
}
