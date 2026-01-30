-- ============================================
-- ADD ORDERS COLUMN TO USERS TABLE
-- ============================================
-- This allows storing orders as JSON when the orders table is not available
-- Run this in Supabase SQL Editor

-- Add orders column to users table if it doesn't exist
ALTER TABLE users 
ADD COLUMN IF NOT EXISTS orders jsonb DEFAULT '[]'::jsonb;

-- Add a comment to document the column
COMMENT ON COLUMN users.orders IS 'Stores user orders as JSON array (fallback when orders table is unavailable)';

-- Create an index for better performance when querying orders
CREATE INDEX IF NOT EXISTS idx_users_orders ON users USING gin(orders);

-- Verify the column was added
SELECT column_name, data_type, column_default 
FROM information_schema.columns 
WHERE table_name = 'users' AND column_name = 'orders';
