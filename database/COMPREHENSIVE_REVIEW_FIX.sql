-- ============================================
-- COMPREHENSIVE REVIEW SYSTEM FIX
-- This script fixes ALL major issues found in the reviews system
-- ============================================

-- ISSUE 1: Fix table references from auth.users to users
-- First, drop existing reviews table if it exists
DROP TABLE IF EXISTS reviews CASCADE;
DROP TABLE IF EXISTS user_ratings_summary CASCADE;

-- Create reviews table with correct references
CREATE TABLE reviews (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    reviewer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    transaction_id UUID NULL,
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    category_ratings JSONB NULL,
    comment TEXT NULL,
    reviewer_type VARCHAR(50) DEFAULT 'user',
    reviewee_type VARCHAR(50) DEFAULT 'user',
    is_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create user_ratings_summary table with correct references
CREATE TABLE user_ratings_summary (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    total_reviews INTEGER DEFAULT 0,
    average_rating DECIMAL(3,2) DEFAULT 0.00,
    honor_score INTEGER DEFAULT 0,
    honor_level VARCHAR(20) DEFAULT 'Bronze',
    category_averages JSONB NULL,
    top_strengths TEXT[] NULL,
    total_interactions INTEGER DEFAULT 0,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX idx_reviews_reviewee ON reviews(reviewee_id);
CREATE INDEX idx_reviews_reviewer ON reviews(reviewer_id);
CREATE INDEX idx_reviews_created_at ON reviews(created_at DESC);
CREATE INDEX idx_reviews_rating ON reviews(rating);
CREATE INDEX idx_user_ratings_summary_honor_score ON user_ratings_summary(honor_score DESC);
CREATE INDEX idx_user_ratings_summary_average_rating ON user_ratings_summary(average_rating DESC);

-- Enable Row Level Security
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_ratings_summary ENABLE ROW LEVEL SECURITY;

-- ISSUE 2: Fix RLS Policies
-- Anyone can read reviews (public information)
CREATE POLICY "Reviews are viewable by everyone" ON reviews
    FOR SELECT USING (true);

-- Users can insert reviews for others (but not themselves)
CREATE POLICY "Users can create reviews" ON reviews
    FOR INSERT WITH CHECK (
        auth.uid() = reviewer_id 
        AND reviewer_id != reviewee_id
    );

-- Users can update their own reviews (within 24 hours)
CREATE POLICY "Users can update own reviews" ON reviews
    FOR UPDATE USING (
        auth.uid() = reviewer_id 
        AND created_at > NOW() - INTERVAL '24 hours'
    );

-- Users can delete their own reviews (within 1 hour)
CREATE POLICY "Users can delete own reviews" ON reviews
    FOR DELETE USING (
        auth.uid() = reviewer_id 
        AND created_at > NOW() - INTERVAL '1 hour'
    );

-- Anyone can read rating summaries (public information)
CREATE POLICY "Rating summaries are viewable by everyone" ON user_ratings_summary
    FOR SELECT USING (true);

-- ISSUE 3: Fix RLS policy for user_ratings_summary (allow trigger function to work)
CREATE POLICY "System can manage rating summaries" ON user_ratings_summary
    FOR ALL USING (true);

-- ISSUE 4: Create fixed trigger function with proper error handling
CREATE OR REPLACE FUNCTION update_user_rating_summary()
RETURNS TRIGGER AS $$
DECLARE
    reviewee_stats RECORD;
    category_stats JSONB;
    honor_lvl VARCHAR(20) DEFAULT 'Bronze';
BEGIN
    -- Calculate stats for the reviewee
    SELECT 
        COUNT(*) as total_reviews,
        ROUND(COALESCE(AVG(rating::DECIMAL), 0), 2) as avg_rating,
        ROUND(COALESCE(AVG(
            CASE 
                WHEN rating >= 4 THEN (rating - 1) * 250 + COUNT(*) * 10
                ELSE (rating - 1) * 250
            END
        ), 0)::INTEGER) as honor_score
    INTO reviewee_stats
    FROM reviews 
    WHERE reviewee_id = COALESCE(NEW.reviewee_id, OLD.reviewee_id);
    
    -- Calculate category averages if category_ratings exist
    SELECT jsonb_object_agg(category, avg_rating)
    INTO category_stats
    FROM (
        SELECT 
            category,
            ROUND(AVG((value::text)::DECIMAL), 2) as avg_rating
        FROM reviews,
             jsonb_each(category_ratings) as cat(category, value)
        WHERE reviewee_id = COALESCE(NEW.reviewee_id, OLD.reviewee_id)
          AND category_ratings IS NOT NULL
        GROUP BY category
    ) cat_avgs;
    
    -- Determine honor level based on score
    IF COALESCE(reviewee_stats.honor_score, 0) >= 800 THEN 
        honor_lvl := 'Diamond';
    ELSIF COALESCE(reviewee_stats.honor_score, 0) >= 600 THEN 
        honor_lvl := 'Platinum';
    ELSIF COALESCE(reviewee_stats.honor_score, 0) >= 400 THEN 
        honor_lvl := 'Gold';
    ELSIF COALESCE(reviewee_stats.honor_score, 0) >= 200 THEN 
        honor_lvl := 'Silver';
    ELSE 
        honor_lvl := 'Bronze';
    END IF;
    
    -- Insert or update the summary
    INSERT INTO user_ratings_summary (
        user_id, 
        total_reviews, 
        average_rating, 
        honor_score,
        honor_level,
        category_averages,
        total_interactions,
        updated_at
    )
    VALUES (
        COALESCE(NEW.reviewee_id, OLD.reviewee_id),
        COALESCE(reviewee_stats.total_reviews, 0),
        COALESCE(reviewee_stats.avg_rating, 0.00),
        COALESCE(reviewee_stats.honor_score, 0),
        honor_lvl,
        category_stats,
        COALESCE(reviewee_stats.total_reviews, 0),
        NOW()
    )
    ON CONFLICT (user_id) 
    DO UPDATE SET
        total_reviews = EXCLUDED.total_reviews,
        average_rating = EXCLUDED.average_rating,
        honor_score = EXCLUDED.honor_score,
        honor_level = EXCLUDED.honor_level,
        category_averages = EXCLUDED.category_averages,
        total_interactions = EXCLUDED.total_interactions,
        updated_at = EXCLUDED.updated_at;
    
    RETURN COALESCE(NEW, OLD);
EXCEPTION
    WHEN others THEN
        -- Log error but don't fail the review insert
        RAISE WARNING 'Failed to update user rating summary: %', SQLERRM;
        RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create the trigger
CREATE TRIGGER update_rating_summary_trigger
    AFTER INSERT OR UPDATE OR DELETE ON reviews
    FOR EACH ROW
    EXECUTE FUNCTION update_user_rating_summary();

-- ISSUE 5: Verify users table has correct structure
-- Add missing columns if they don't exist
DO $$
BEGIN
    -- Ensure role column uses proper values
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'users' AND column_name = 'role') THEN
        -- Update the role constraint to match what the app expects
        ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
        ALTER TABLE users ADD CONSTRAINT users_role_check 
            CHECK (role IN ('Farmer', 'Worker', 'Buyer', 'Shop Owner', 'Equipment Holder'));
        RAISE NOTICE 'Updated role constraint';
    END IF;
END $$;

-- ISSUE 6: Create sample test data for validation
-- Insert a test review to verify everything works
-- (You can remove this after testing)
-- DO $$
-- DECLARE
--     test_reviewer UUID;
--     test_reviewee UUID;
-- BEGIN
--     -- Get two different users for testing
--     SELECT id INTO test_reviewer FROM users LIMIT 1;
--     SELECT id INTO test_reviewee FROM users WHERE id != test_reviewer LIMIT 1;
    
--     IF test_reviewer IS NOT NULL AND test_reviewee IS NOT NULL THEN
--         INSERT INTO reviews (
--             reviewer_id, reviewee_id, rating, comment,
--             reviewer_type, reviewee_type
--         ) VALUES (
--             test_reviewer, test_reviewee, 5, 'Test review - excellent service!',
--             'Farmer', 'Buyer'
--         );
--         RAISE NOTICE 'Test review created successfully';
--     END IF;
-- END $$;

-- Verify the fix worked
SELECT 'Reviews table created' as status, count(*) as review_count FROM reviews;
SELECT 'User ratings summary table created' as status, count(*) as summary_count FROM user_ratings_summary;