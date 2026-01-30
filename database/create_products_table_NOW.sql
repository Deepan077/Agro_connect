-- ============================================
-- CREATE PRODUCTS TABLE - RUN THIS IN SUPABASE NOW
-- This script creates the missing products table
-- ============================================

-- Step 1: Drop products table if it exists (clean slate)
DROP TABLE IF EXISTS products CASCADE;

-- Step 2: Create products table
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

-- Step 3: Add indexes for performance
CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);

-- Step 4: Add updated_at trigger (if update function exists)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'update_updated_at_column') THEN
    CREATE TRIGGER update_products_updated_at 
    BEFORE UPDATE ON products 
    FOR EACH ROW 
    EXECUTE FUNCTION update_updated_at_column();
    RAISE NOTICE 'Trigger added successfully';
  ELSE
    RAISE NOTICE 'Trigger function does not exist, skipping trigger creation';
  END IF;
END $$;

-- Step 5: Enable Row Level Security
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Step 6: Create RLS policies
CREATE POLICY "Shop owners can manage own products"
  ON products FOR ALL
  USING (auth.uid()::text = seller_id::text);

CREATE POLICY "All authenticated users can view products"
  ON products FOR SELECT
  USING (auth.role() = 'authenticated');

-- Step 7: Success message
SELECT '✅ Products table created successfully!' as status;
SELECT 'Go to Supabase Table Editor and verify products table exists' as next_step;
