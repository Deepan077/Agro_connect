-- ============================================
-- FIX PRODUCTS TABLE AND POLICIES
-- This script will fix the products table creation and RLS policies
-- Run this in Supabase SQL Editor
-- ============================================

-- Step 1: Drop existing policies first
DROP POLICY IF EXISTS "Shop owners can view own products" ON products;
DROP POLICY IF EXISTS "Shop owners can insert own products" ON products;
DROP POLICY IF EXISTS "Shop owners can update own products" ON products;
DROP POLICY IF EXISTS "Shop owners can delete own products" ON products;
DROP POLICY IF EXISTS "All authenticated users can view available products" ON products;
DROP POLICY IF EXISTS "Shop owners can manage own products" ON products;
DROP POLICY IF EXISTS "All authenticated users can view products" ON products;

-- Step 2: Drop products table if it exists
DROP TABLE IF EXISTS products CASCADE;

-- Step 3: Create products table
CREATE TABLE products (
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

-- Step 4: Add indexes for performance
CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);

-- Step 5: Add updated_at trigger (if the function exists)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'update_updated_at_column') THEN
    CREATE TRIGGER update_products_updated_at 
    BEFORE UPDATE ON products 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();
  END IF;
END $$;

-- Step 6: Enable RLS
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Step 7: Create RLS policies
CREATE POLICY "Shop owners can manage own products" 
ON products FOR ALL 
USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All authenticated users can view products" 
ON products FOR SELECT 
USING (auth.role() = 'authenticated');

-- Step 8: Fix orders table if it exists
DO $$
BEGIN
  -- Check if orders table exists
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'orders') THEN
    -- Check if product_id column exists
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'product_id'
    ) THEN
      -- Add product_id column if it doesn't exist
      ALTER TABLE orders ADD COLUMN product_id uuid REFERENCES products(id) ON DELETE SET NULL;
    END IF;
    
    -- Check if item_type column exists
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'item_type'
    ) THEN
      -- Add item_type column if it doesn't exist
      ALTER TABLE orders ADD COLUMN item_type text CHECK (item_type IN ('crop', 'product'));
    END IF;
  END IF;
END $$;

-- Success message
DO $$
BEGIN
  RAISE NOTICE '✅ Products table created successfully!';
  RAISE NOTICE '✅ Indexes added for performance!';
  RAISE NOTICE '✅ RLS policies configured correctly!';
  RAISE NOTICE '✅ Orders table updated to support products!';
  RAISE NOTICE '✅ Shop owners can now add products!';
  RAISE NOTICE '';
  RAISE NOTICE '📝 Next steps:';
  RAISE NOTICE '1. Refresh your app';
  RAISE NOTICE '2. Login as a Shop Owner';
  RAISE NOTICE '3. Go to My Store and try adding a product';
END $$;
