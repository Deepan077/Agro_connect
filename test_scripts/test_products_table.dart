import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  // Initialize Supabase (replace with your actual URL and anon key)
  await Supabase.initialize(
    url: 'YOUR_SUPABASE_URL',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );

  final supabase = Supabase.instance.client;

  try {
    // Test 1: Check if products table exists
    print('Testing products table access...');

    // Try to select from products table
    await supabase.from('products').select().limit(1);
    print('✅ Products table exists and is accessible');

    // Test 2: Try to insert a test product
    print('Testing product insertion...');

    final testProduct = {
      'seller_id': '00000000-0000-0000-0000-000000000000', // dummy UUID
      'name': 'Test Product',
      'category': 'Fertilizers',
      'description': 'Test product for debugging',
      'price': 100.0,
      'stock_quantity': 10,
      'unit': 'piece',
      'status': 'available',
    };

    final response =
        await supabase.from('products').insert(testProduct).select();
    print('✅ Product insertion successful: $response');

    // Clean up test product
    if (response.isNotEmpty) {
      await supabase.from('products').delete().eq('id', response[0]['id']);
      print('✅ Test product cleaned up');
    }
  } catch (error) {
    print('❌ Error: $error');
    print('Error type: ${error.runtimeType}');

    if (error.toString().contains('relation "products" does not exist')) {
      print(
        '🔧 SOLUTION: Run the database/fix_products_table.sql script in Supabase SQL Editor',
      );
    } else if (error.toString().contains('permission denied')) {
      print(
        '🔧 SOLUTION: Check RLS policies - run the database/fix_products_table.sql script',
      );
    } else if (error.toString().contains('violates foreign key constraint')) {
      print(
        '🔧 SOLUTION: The seller_id references a non-existent user. Make sure you are logged in.',
      );
    }
  }
}
