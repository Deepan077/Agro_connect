-- ALTERNATIVE: Add products as JSONB column to users table
-- This way we don't need a separate products table

-- Add a products column to the users table if it doesn't exist
ALTER TABLE users ADD COLUMN IF NOT EXISTS products JSONB DEFAULT '[]'::jsonb;

-- Create an index for better performance
CREATE INDEX IF NOT EXISTS users_products_idx ON users USING GIN (products);
