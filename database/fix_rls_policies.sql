-- ============================================
-- FIX RLS POLICIES FOR USER REGISTRATION
-- ============================================

-- Temporarily disable RLS on users table for testing
-- (You can re-enable after registration works)
ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- OR if you want to keep RLS enabled, use these updated policies:

-- Drop existing policies
DROP POLICY IF EXISTS "Users can view all profiles" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Users can insert own profile" ON users;

-- Create more permissive policies for registration
CREATE POLICY "Allow authenticated users to read all profiles" 
ON users FOR SELECT 
USING (auth.role() = 'authenticated');

CREATE POLICY "Allow users to insert their own profile" 
ON users FOR INSERT 
WITH CHECK (auth.uid()::text = id::text);

CREATE POLICY "Allow users to update their own profile" 
ON users FOR UPDATE 
USING (auth.uid()::text = id::text);

-- Ensure the service role can do everything (for app operations)
CREATE POLICY "Service role can do everything" 
ON users FOR ALL 
USING (auth.role() = 'service_role');

-- ============================================
-- ALTERNATIVE: SIMPLER APPROACH - DISABLE RLS
-- ============================================
-- If the above doesn't work, just run this:
-- ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- Re-enable later with:
-- ALTER TABLE users ENABLE ROW LEVEL SECURITY;