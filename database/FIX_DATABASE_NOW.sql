-- ============================================
-- FIXED SQL - RUN THIS IN SUPABASE SQL EDITOR NOW
-- This creates products table with EXACT columns the app uses
-- ============================================

-- Part 1: Drop existing products table and policies
-- ============================================
DROP POLICY IF EXISTS "Shop owners can manage own products" ON products;
DROP POLICY IF EXISTS "All authenticated users can view products" ON products;
DROP TABLE IF EXISTS products CASCADE;

-- Part 2: Create products table with ALL required columns
-- ============================================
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
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT products_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES users(id) ON DELETE CASCADE
);

-- Part 3: Add indexes for performance
-- ============================================
CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);
CREATE INDEX idx_products_created_at ON products(created_at);

-- Part 4: Enable Row Level Security
-- ============================================
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Part 5: Create RLS policies
-- ============================================
CREATE POLICY "Shop owners can manage own products"
  ON products FOR ALL
  USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All authenticated users can view products"
  ON products FOR SELECT
  USING (auth.role() = 'authenticated');

-- Part 6: Add trigger for updated_at (if function exists)
-- ============================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'update_updated_at_column') THEN
    CREATE TRIGGER update_products_updated_at 
    BEFORE UPDATE ON products 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();
  END IF;
END $$;

-- Part 7: Update orders table to support products (if orders exists)
-- ============================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'orders') THEN
    
    -- Add product_id column if missing
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'product_id'
    ) THEN
      ALTER TABLE orders ADD COLUMN product_id uuid;
      ALTER TABLE orders ADD CONSTRAINT orders_product_id_fkey 
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL;
    END IF;
    
    -- Add item_type column if missing
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'item_type'
    ) THEN
      ALTER TABLE orders ADD COLUMN item_type text CHECK (item_type IN ('crop', 'product'));
    END IF;
    
  END IF;
END $$;

-- Part 8: Success message and verification
-- ============================================
DO $$
BEGIN
  RAISE NOTICE '';
  RAISE NOTICE '========================================';
  RAISE NOTICE '✅ PRODUCTS TABLE CREATED SUCCESSFULLY!';
  RAISE NOTICE '========================================';
  RAISE NOTICE '';
  RAISE NOTICE 'Table: products';
  RAISE NOTICE 'Columns: id, seller_id, name, category, description,';
  RAISE NOTICE '         price, stock_quantity, unit, images, status,';
  RAISE NOTICE '         created_at, updated_at';
  RAISE NOTICE '';
  RAISE NOTICE 'Next steps:';
  RAISE NOTICE '1. Go to Table Editor - verify products table exists';
  RAISE NOTICE '2. Restart your Flutter app';
  RAISE NOTICE '3. Login as Shop Owner';
  RAISE NOTICE '4. Try adding a product in My Store';
  RAISE NOTICE '';
END $$;

SELECT '✅ Setup complete!' as status, 'Check Supabase Table Editor for products table' as next_step;

-- Part 2: Ensure orders table supports products
-- ============================================
DO $$
BEGIN
  -- Check if orders table exists
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'orders') THEN
    
    -- Add product_id column if it doesn't exist
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'product_id'
    ) THEN
      ALTER TABLE orders ADD COLUMN product_id uuid REFERENCES products(id) ON DELETE SET NULL;
      RAISE NOTICE 'Added product_id column to orders table';
    END IF;
    
    -- Add item_type column if it doesn't exist
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns 
      WHERE table_name = 'orders' AND column_name = 'item_type'
    ) THEN
      ALTER TABLE orders ADD COLUMN item_type text CHECK (item_type IN ('crop', 'product'));
      RAISE NOTICE 'Added item_type column to orders table';
    END IF;
    
  ELSE
    RAISE NOTICE 'Orders table does not exist yet - will be created later';
  END IF;
END $$;

-- Part 3: Add trigger for updated_at if function exists
-- ============================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'update_updated_at_column') THEN
    DROP TRIGGER IF EXISTS update_products_updated_at ON products;
    CREATE TRIGGER update_products_updated_at 
    BEFORE UPDATE ON products 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();
    RAISE NOTICE '✅ Trigger added successfully';
  END IF;
END $$;

-- Part 4: Verify and report status
-- ============================================
DO $$
DECLARE
  product_count integer;
  order_count integer;
BEGIN
  SELECT COUNT(*) INTO product_count FROM information_schema.tables WHERE table_name = 'products';
  SELECT COUNT(*) INTO order_count FROM information_schema.tables WHERE table_name = 'orders';
  
  RAISE NOTICE '';
  RAISE NOTICE '========================================';
  RAISE NOTICE '✅ SETUP COMPLETE!';
  RAISE NOTICE '========================================';
  
  IF product_count > 0 THEN
    RAISE NOTICE '✅ Products table: EXISTS';
  ELSE
    RAISE NOTICE '❌ Products table: MISSING';
  END IF;
  
  IF order_count > 0 THEN
    RAISE NOTICE '✅ Orders table: EXISTS';
  ELSE
    RAISE NOTICE '⚠️  Orders table: NOT FOUND (will be created by full schema)';
  END IF;
  
  RAISE NOTICE '';
  RAISE NOTICE 'Next steps:';
  RAISE NOTICE '1. Go to Table Editor and verify "products" table exists';
  RAISE NOTICE '2. Restart your Flutter app';
  RAISE NOTICE '3. Login as Shop Owner';
  RAISE NOTICE '4. Try adding a product';
  RAISE NOTICE '';
END $$;

SELECT '✅ Database fix complete!' as status;
