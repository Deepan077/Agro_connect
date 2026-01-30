-- ============================================
-- ORDERS TABLE - MATCHES CURRENT CODE
-- ============================================
-- Run this in Supabase SQL Editor
-- This creates the orders table with only the columns that the app actually uses

-- Drop existing table if you want to recreate (WARNING: This deletes all data!)
-- DROP TABLE IF EXISTS orders CASCADE;

CREATE TABLE IF NOT EXISTS orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  seller_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  crop_id uuid REFERENCES crops(id) ON DELETE SET NULL,
  product_name text NOT NULL,
  quantity numeric NOT NULL,
  unit text NOT NULL,
  price_per_unit numeric NOT NULL,
  total_amount numeric NOT NULL,
  delivery_date date,
  status text DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'packed', 'shipped', 'delivered', 'cancelled', 'returned')),
  payment_status text DEFAULT 'pending' CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================
CREATE INDEX IF NOT EXISTS idx_orders_buyer_id ON orders(buyer_id);
CREATE INDEX IF NOT EXISTS idx_orders_seller_id ON orders(seller_id);
CREATE INDEX IF NOT EXISTS idx_orders_crop_id ON orders(crop_id);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(status);
CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at DESC);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- Policy: Users can view their own orders (as buyer or seller)
CREATE POLICY "Users can view their own orders"
  ON orders
  FOR SELECT
  USING (
    auth.uid() = buyer_id OR 
    auth.uid() = seller_id
  );

-- Policy: Buyers can create orders
CREATE POLICY "Buyers can create orders"
  ON orders
  FOR INSERT
  WITH CHECK (auth.uid() = buyer_id);

-- Policy: Sellers and buyers can update their orders
CREATE POLICY "Users can update their orders"
  ON orders
  FOR UPDATE
  USING (
    auth.uid() = buyer_id OR 
    auth.uid() = seller_id
  );

-- Policy: Users can delete their own orders (optional - you may want to restrict this)
CREATE POLICY "Users can delete their orders"
  ON orders
  FOR DELETE
  USING (
    auth.uid() = buyer_id OR 
    auth.uid() = seller_id
  );

-- ============================================
-- TRIGGER FOR UPDATED_AT
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Drop trigger if exists, then create it
DROP TRIGGER IF EXISTS update_orders_updated_at ON orders;

CREATE TRIGGER update_orders_updated_at
  BEFORE UPDATE ON orders
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- VERIFICATION QUERY
-- ============================================
-- Run this to verify the table was created correctly:
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns 
-- WHERE table_name = 'orders' 
-- ORDER BY ordinal_position;
