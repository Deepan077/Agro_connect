import 'package:supabase_flutter/supabase_flutter.dart';

/// Run this script to create the products table in your Supabase database
/// Usage: dart run create_products_table_script.dart
void main() async {
  print('🚀 Creating products table in Supabase...\n');

  try {
    // Initialize Supabase with your credentials
    await Supabase.initialize(
      url: 'https://nptnisllrrylrfoboyuw.supabase.co',
      anonKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE',
    );

    final supabase = Supabase.instance.client;

    // SQL to create products table
    final sql = '''
-- Drop existing
DROP POLICY IF EXISTS "Shop owners can manage own products" ON products;
DROP POLICY IF EXISTS "All authenticated users can view products" ON products;
DROP TABLE IF EXISTS products CASCADE;

-- Create products table
CREATE TABLE products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id uuid NOT NULL,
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

-- Add indexes
CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);
CREATE INDEX idx_products_created_at ON products(created_at);

-- Enable RLS
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Shop owners can manage own products"
  ON products FOR ALL
  USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All authenticated users can view products"
  ON products FOR SELECT
  USING (auth.role() = 'authenticated');
''';

    print('Executing SQL...');
    await supabase.rpc('exec_sql', params: {'sql': sql});

    print('\n✅ SUCCESS! Products table created!');
    print('✅ RLS policies configured!');
    print('\n📋 Next steps:');
    print('1. Restart your Flutter app');
    print('2. Login as Shop Owner');
    print('3. Try adding a product');
  } catch (e) {
    print('\n❌ ERROR: $e');
    print('\n⚠️  Note: Supabase anon key cannot execute DDL (CREATE TABLE).');
    print('   You MUST run the SQL in Supabase SQL Editor in the dashboard.');
    print('\n📝 MANUAL STEPS REQUIRED:');
    print('1. Go to: https://supabase.com/dashboard');
    print('2. Open your project: nptnisllrrylrfoboyuw');
    print('3. Click "SQL Editor" in left sidebar');
    print('4. Copy the SQL from: database/SIMPLE_FIX_products.sql');
    print('5. Paste and click RUN');
  }
}
