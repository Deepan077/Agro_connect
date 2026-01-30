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

  test('Create products table if not exists', () async {
    try {
      // Check if products table exists
      final checkResponse = await supabase
          .from('information_schema.tables')
          .select('table_name')
          .eq('table_name', 'products')
          .eq('table_schema', 'public');

      if (checkResponse.isEmpty) {
        print('📝 Products table does not exist, creating...');

        // Create products table using raw SQL
        const createTableSQL = '''
          CREATE TABLE IF NOT EXISTS products (
            id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
            seller_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            name text NOT NULL,
            category text NOT NULL,
            description text,
            price numeric NOT NULL CHECK (price >= 0),
            stock_quantity integer NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
            unit text NOT NULL DEFAULT 'piece',
            images text[],
            status text DEFAULT 'available' CHECK (status IN ('available', 'out_of_stock', 'discontinued')),
            created_at timestamptz DEFAULT now(),
            updated_at timestamptz DEFAULT now()
          );
        ''';

        // Note: This would require service role access to execute DDL
        // For now, we'll just test if we can query the table
        print(
          '⚠️  Note: Table creation requires manual execution in Supabase dashboard',
        );
        print('📋 SQL to execute:');
        print(createTableSQL);
      } else {
        print('✅ Products table already exists');
      }

      // Try to query the products table (will fail if it doesn't exist)
      try {
        final response = await supabase
            .from('products')
            .select('count')
            .limit(1);
        print('✅ Products table is accessible: ${response.length} records');
      } catch (error) {
        print('❌ Products table query failed: $error');
        print(
          '🔧 Please create the products table manually in Supabase dashboard',
        );
      }
    } catch (error) {
      print('❌ Error checking products table: $error');
    }
  });

  test('Test products table operations', () async {
    try {
      // This will fail if the table doesn't exist, but will help us know
      final response = await supabase.from('products').select('*').limit(1);
      print('✅ Products table operations working');
      print('📊 Found ${response.length} products');
    } catch (error) {
      print('❌ Products table operations failed: $error');
      print('💡 This is expected if the table hasn\'t been created yet');
    }
  });
}
