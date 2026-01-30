-- ULTRA SIMPLE VERSION - Run this if other scripts fail
-- Step by step table creation

-- Step 1: Drop existing table if it exists
DROP TABLE IF EXISTS products CASCADE;

-- Step 2: Create the products table
CREATE TABLE products (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  seller_id uuid NOT NULL,
  name text NOT NULL,
  category text NOT NULL,
  description text,
  price decimal(10,2) NOT NULL,
  stock_quantity integer NOT NULL DEFAULT 0,
  unit text NOT NULL DEFAULT 'piece',
  images text,
  status text DEFAULT 'available',
  created_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at timestamp with time zone DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Step 3: Create indexes
CREATE INDEX IF NOT EXISTS products_seller_id_idx ON products(seller_id);
CREATE INDEX IF NOT EXISTS products_status_idx ON products(status);

-- Step 4: Enable Row Level Security
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Step 5: Create RLS policies
CREATE POLICY "Enable read access for authenticated users" ON products
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Enable insert for authenticated users" ON products
  FOR INSERT WITH CHECK (auth.uid()::text = seller_id::text);

CREATE POLICY "Enable update for owners" ON products
  FOR UPDATE USING (auth.uid()::text = seller_id::text);

CREATE POLICY "Enable delete for owners" ON products
  FOR DELETE USING (auth.uid()::text = seller_id::text);
