-- Add products column to users table
-- This allows storing products as a JSON collection

ALTER TABLE users 
ADD COLUMN IF NOT EXISTS products jsonb DEFAULT '[]'::jsonb;

-- Add index for better performance
CREATE INDEX IF NOT EXISTS users_products_idx ON users USING GIN (products);

-- Verify the column was added
SELECT column_name, data_type, column_default 
FROM information_schema.columns 
WHERE table_name = 'users' AND column_name = 'products';
