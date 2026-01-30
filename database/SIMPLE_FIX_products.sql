-- ============================================
-- SIMPLE FIX - Use this if the main script fails
-- Creates products table WITHOUT foreign key to users
-- ============================================

-- Drop existing
DROP POLICY IF EXISTS "Shop owners can manage own products" ON products;
DROP POLICY IF EXISTS "All authenticated users can view products" ON products;
DROP TABLE IF EXISTS products CASCADE;

-- Create products table (NO foreign key constraint)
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

-- Success message
SELECT '✅ Products table created (simple version)!' as status;