import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Test equipment holder registration
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://nptnisllrrylrfoboyuw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
  );

  await testEquipmentHolderRegistration();
}

Future<void> testEquipmentHolderRegistration() async {
  print('🔍 Testing Equipment Holder Registration...');

  final client = Supabase.instance.client;

  try {
    print('📊 Step 1: Testing database connection...');

    // Test basic database access
    await client.from('users').select('count').limit(1);
    print('✅ Database connection successful');

    print('📊 Step 2: Testing equipment holder auth user creation...');

    // Test creating an equipment holder auth user
    final authResponse = await client.auth.signUp(
      email: 'equipmentholder${DateTime.now().millisecondsSinceEpoch}@test.com',
      password: 'TestPassword123',
      data: {
        'name': 'Test Equipment Holder',
        'role': 'Equipment Holder',
        'phone_number': '9876543210',
      },
    );

    if (authResponse.user != null) {
      print('✅ Auth user created: ${authResponse.user!.id}');
      print('📱 Auth user metadata: ${authResponse.user!.userMetadata}');

      // Wait for trigger
      await Future.delayed(const Duration(seconds: 2));

      print('📊 Step 3: Checking if equipment holder profile was created...');

      final userProfile =
          await client
              .from('users')
              .select()
              .eq('id', authResponse.user!.id)
              .maybeSingle();

      if (userProfile != null) {
        print('✅ Equipment holder profile created: $userProfile');
        print('🎯 Role in database: ${userProfile['role']}');
      } else {
        print(
          '❌ Profile not found - trigger failed, testing manual creation...',
        );

        // Test the database function fallback
        print('📊 Step 4: Testing database function fallback...');
        try {
          final functionResponse = await client.rpc(
            'create_user_profile',
            params: {
              'user_id': authResponse.user!.id,
              'user_email':
                  'equipmentholder${DateTime.now().millisecondsSinceEpoch}@test.com',
              'user_name': 'Test Equipment Holder',
              'user_role': 'Equipment Holder',
              'user_phone': '9876543210',
            },
          );

          print('Database function response: $functionResponse');

          if (functionResponse == true) {
            print('✅ Database function fallback successful!');

            // Verify the profile was created
            final verifyProfile =
                await client
                    .from('users')
                    .select()
                    .eq('id', authResponse.user!.id)
                    .maybeSingle();

            if (verifyProfile != null) {
              print(
                '✅ Equipment holder profile verified: ${verifyProfile['role']}',
              );
            }
          } else {
            print('❌ Database function fallback failed');
          }
        } catch (functionError) {
          print('❌ Database function error: $functionError');
        }
      }
    } else {
      print('❌ Failed to create equipment holder auth user');
      print('📋 Session: ${authResponse.session}');
    }
  } catch (error) {
    print('❌ Error during equipment holder test: $error');
    print('📋 Error type: ${error.runtimeType}');
  }

  print('🏁 Equipment holder test completed');
}
