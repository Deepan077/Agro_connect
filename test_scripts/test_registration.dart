import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Simple test to check if we can create users in the database
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://nptnisllrrylrfoboyuw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
  );

  await testUserRegistration();
}

Future<void> testUserRegistration() async {
  print('🔍 Testing Supabase User Registration...');

  final client = Supabase.instance.client;

  try {
    print('📊 Step 1: Testing database connection...');

    // Test basic database access
    final testResponse = await client.from('users').select('count').limit(1);
    print('✅ Database connection successful: $testResponse');

    print('📊 Step 2: Testing auth user creation...');

    // Test creating an auth user
    final authResponse = await client.auth.signUp(
      email: 'testuser@example.com',
      password: 'TestPassword123',
      data: {
        'name': 'Test User',
        'role': 'Farmer',
        'phone_number': '1234567890',
      },
    );

    if (authResponse.user != null) {
      print('✅ Auth user created: ${authResponse.user!.id}');
      print('📱 Auth user metadata: ${authResponse.user!.userMetadata}');

      // Wait for trigger
      await Future.delayed(const Duration(seconds: 2));

      print('📊 Step 3: Checking if user profile was created by trigger...');

      final userProfile =
          await client
              .from('users')
              .select()
              .eq('id', authResponse.user!.id)
              .maybeSingle();

      if (userProfile != null) {
        print('✅ User profile created by trigger: $userProfile');
      } else {
        print('❌ Trigger failed, trying manual creation...');

        // Try manual creation
        final manualUser = {
          'id': authResponse.user!.id,
          'email': 'testuser@example.com',
          'name': 'Test User',
          'role': 'Farmer',
          'phone_number': '1234567890',
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        print('📊 Step 4: Attempting manual user creation...');
        print('👤 User data: $manualUser');

        final insertResponse =
            await client.from('users').upsert(manualUser).select();

        print('✅ Manual creation successful: $insertResponse');
      }
    } else {
      print('❌ Failed to create auth user');
    }
  } catch (error) {
    print('❌ Error during test: $error');
    print('📋 Error type: ${error.runtimeType}');

    if (error.toString().contains('violates row-level security')) {
      print(
        '🔒 RLS Policy Issue: The row-level security policies are blocking the insertion',
      );
    } else if (error.toString().contains('duplicate key')) {
      print('🔑 Duplicate Key: User already exists');
    } else if (error.toString().contains('violates check constraint')) {
      print(
        '⚠️ Check Constraint: Invalid role value or other constraint violation',
      );
    }
  }

  print('🏁 Test completed');
}
