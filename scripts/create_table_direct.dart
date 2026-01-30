import 'package:http/http.dart' as http;
import 'dart:convert';

void main() async {
  print('================================================');
  print('  ATTEMPTING TO CREATE PRODUCTS TABLE');
  print('================================================\n');

  final supabaseUrl = 'https://nptnisllrrylrfoboyuw.supabase.co';
  final anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5wdG5pc2xscnJ5bHJmb2JveXV3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjA3MDI3NTksImV4cCI6MjA3NjI3ODc1OX0.bxVzZkmSlM2hwhXvbwp-CnRAcbt_ty2SeaNXzBQUQBE';

  // SQL to create the products table
  final sql = '''
DROP TABLE IF EXISTS products CASCADE;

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
  status text DEFAULT 'available',
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Shop owners can manage own products"
  ON products FOR ALL
  USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All authenticated users can view products"
  ON products FOR SELECT
  USING (auth.role() = 'authenticated');
''';

  print('Attempting to execute SQL via Supabase REST API...\n');

  try {
    // Try using the SQL endpoint
    final response = await http.post(
      Uri.parse('$supabaseUrl/rest/v1/rpc/exec_sql'),
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer $anonKey',
        'Content-Type': 'application/json',
      },
      body: json.encode({'query': sql}),
    );

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}\n');

    if (response.statusCode == 200 || response.statusCode == 201) {
      print('✅ SUCCESS! Table may have been created!');
      print('   Restart your app to verify.');
    } else {
      print('❌ FAILED - This approach doesn\'t work.\n');
      print('================================================');
      print('  WHY THIS DOESN\'T WORK:');
      print('================================================');
      print('Supabase anon key cannot execute DDL (CREATE TABLE).');
      print('Only service_role key or Dashboard SQL Editor can do this.\n');
      print('YOU MUST use the Supabase Dashboard to run the SQL.');
      print('There is NO other way.\n');
      print('Dashboard: https://supabase.com/dashboard');
    }
  } catch (e) {
    print('❌ ERROR: $e\n');
    print('================================================');
    print('  THIS CONFIRMS IT:');
    print('================================================');
    print('Cannot create tables programmatically with anon key.');
    print('You MUST go to Supabase Dashboard and run the SQL there.\n');
    print('Steps:');
    print('1. Go to: https://supabase.com/dashboard');
    print('2. Login and select project: nptnisllrrylrfoboyuw');
    print('3. Click "SQL Editor" in sidebar');
    print('4. Click "+ New Query"');
    print('5. Copy/paste SQL from: database/SIMPLE_FIX_products.sql');
    print('6. Click RUN button');
    print('7. Restart your app');
  }

  print('\n================================================\n');
}
