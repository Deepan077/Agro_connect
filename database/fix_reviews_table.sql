-- ============================================
-- FIX REVIEWS TABLE - ADD MISSING COLUMNS
-- This script adds the missing reviewee_type column to the reviews table
-- ============================================

-- Check if reviewee_type column exists, if not add it
DO $$
BEGIN
    -- Check if reviewee_type column exists
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'reviews' 
        AND column_name = 'reviewee_type'
    ) THEN
        -- Add the missing column
        ALTER TABLE reviews ADD COLUMN reviewee_type VARCHAR(50) DEFAULT 'user';
        RAISE NOTICE 'Added reviewee_type column to reviews table';
    ELSE
        RAISE NOTICE 'reviewee_type column already exists';
    END IF;

    -- Check if reviewer_type column exists, if not add it
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'reviews' 
        AND column_name = 'reviewer_type'
    ) THEN
        -- Add the missing column
        ALTER TABLE reviews ADD COLUMN reviewer_type VARCHAR(50) DEFAULT 'user';
        RAISE NOTICE 'Added reviewer_type column to reviews table';
    ELSE
        RAISE NOTICE 'reviewer_type column already exists';
    END IF;

    -- Check if category_ratings column exists, if not add it
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'reviews' 
        AND column_name = 'category_ratings'
    ) THEN
        -- Add the missing column
        ALTER TABLE reviews ADD COLUMN category_ratings JSONB NULL;
        RAISE NOTICE 'Added category_ratings column to reviews table';
    ELSE
        RAISE NOTICE 'category_ratings column already exists';
    END IF;

    -- Check if is_verified column exists, if not add it
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'reviews' 
        AND column_name = 'is_verified'
    ) THEN
        -- Add the missing column
        ALTER TABLE reviews ADD COLUMN is_verified BOOLEAN DEFAULT FALSE;
        RAISE NOTICE 'Added is_verified column to reviews table';
    ELSE
        RAISE NOTICE 'is_verified column already exists';
    END IF;
END $$;

-- Update existing reviews to have proper reviewee_type values based on users table
UPDATE reviews 
SET reviewee_type = COALESCE(users.role, 'user')
FROM users 
WHERE reviews.reviewee_id = users.id 
AND reviews.reviewee_type = 'user';

-- Update existing reviews to have proper reviewer_type values based on users table
UPDATE reviews 
SET reviewer_type = COALESCE(users.role, 'user')
FROM users 
WHERE reviews.reviewer_id = users.id 
AND reviews.reviewer_type = 'user';

-- Verify the table structure
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns 
WHERE table_name = 'reviews' 
ORDER BY ordinal_position;