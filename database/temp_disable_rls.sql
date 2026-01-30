-- ============================================
-- TEMPORARY RLS DISABLE FOR TESTING
-- Run this in Supabase SQL Editor to test registration
-- ============================================

-- Temporarily disable RLS on users table
ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- If you want to verify, check if users can now register
-- After registration works, you can re-enable with:
-- ALTER TABLE users ENABLE ROW LEVEL SECURITY;