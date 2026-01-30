-- AgroConnect Reviews System Database Schema
-- Run this script in your Supabase SQL editor to create the review system tables

-- First, let's create the reviews table
CREATE TABLE IF NOT EXISTS reviews (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    reviewer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    transaction_id UUID NULL, -- Reference to orders/transactions if exists
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    category_ratings JSONB NULL, -- Store category-specific ratings
    comment TEXT NULL,
    reviewer_type VARCHAR(50) DEFAULT 'user',
    reviewee_type VARCHAR(50) DEFAULT 'user',
    is_verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User ratings summary table for performance optimization
CREATE TABLE IF NOT EXISTS user_ratings_summary (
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
CREATE INDEX IF NOT EXISTS idx_reviews_reviewee ON reviews(reviewee_id);
CREATE INDEX IF NOT EXISTS idx_reviews_reviewer ON reviews(reviewer_id);
CREATE INDEX IF NOT EXISTS idx_reviews_created_at ON reviews(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reviews_rating ON reviews(rating);
CREATE INDEX IF NOT EXISTS idx_user_ratings_summary_honor_score ON user_ratings_summary(honor_score DESC);
CREATE INDEX IF NOT EXISTS idx_user_ratings_summary_average_rating ON user_ratings_summary(average_rating DESC);

-- Enable Row Level Security
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_ratings_summary ENABLE ROW LEVEL SECURITY;

-- RLS Policies for reviews table

-- Anyone can read reviews (public information)
DROP POLICY IF EXISTS "Reviews are viewable by everyone" ON reviews;
CREATE POLICY "Reviews are viewable by everyone" ON reviews
    FOR SELECT USING (true);

-- Users can insert reviews for others (but not themselves)
DROP POLICY IF EXISTS "Users can create reviews" ON reviews;
CREATE POLICY "Users can create reviews" ON reviews
    FOR INSERT WITH CHECK (
        auth.uid() = reviewer_id 
        AND reviewer_id != reviewee_id
    );

-- Users can update their own reviews (within 24 hours)
DROP POLICY IF EXISTS "Users can update own reviews" ON reviews;
CREATE POLICY "Users can update own reviews" ON reviews
    FOR UPDATE USING (
        auth.uid() = reviewer_id 
        AND created_at > NOW() - INTERVAL '24 hours'
    );

-- Users can delete their own reviews (within 1 hour)
DROP POLICY IF EXISTS "Users can delete own reviews" ON reviews;
CREATE POLICY "Users can delete own reviews" ON reviews
    FOR DELETE USING (
        auth.uid() = reviewer_id 
        AND created_at > NOW() - INTERVAL '1 hour'
    );

-- RLS Policies for user_ratings_summary table

-- Anyone can read rating summaries (public information)
DROP POLICY IF EXISTS "Rating summaries are viewable by everyone" ON user_ratings_summary;
CREATE POLICY "Rating summaries are viewable by everyone" ON user_ratings_summary
    FOR SELECT USING (true);

-- Only the system can insert/update rating summaries (via triggers)
DROP POLICY IF EXISTS "System can manage rating summaries" ON user_ratings_summary;
CREATE POLICY "System can manage rating summaries" ON user_ratings_summary
    FOR ALL USING (auth.role() = 'service_role');

-- Function to update user rating summary
CREATE OR REPLACE FUNCTION update_user_rating_summary()
RETURNS TRIGGER AS $$
DECLARE
    reviewee_stats RECORD;
    category_stats JSONB;
BEGIN
    -- Calculate stats for the reviewee
    SELECT 
        COUNT(*) as total_reviews,
        ROUND(AVG(rating::DECIMAL), 2) as avg_rating,
        ROUND(AVG(
            CASE 
                WHEN rating >= 4 THEN (rating - 1) * 250 + COUNT(*) * 10
                ELSE (rating - 1) * 250
            END
        )::INTEGER) as honor_score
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
    DECLARE honor_lvl VARCHAR(20);
    BEGIN
        CASE 
            WHEN reviewee_stats.honor_score >= 800 THEN honor_lvl := 'Diamond';
            WHEN reviewee_stats.honor_score >= 600 THEN honor_lvl := 'Platinum';
            WHEN reviewee_stats.honor_score >= 400 THEN honor_lvl := 'Gold';
            WHEN reviewee_stats.honor_score >= 200 THEN honor_lvl := 'Silver';
            ELSE honor_lvl := 'Bronze';
        END CASE;
    END;
    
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
        reviewee_stats.total_reviews,
        reviewee_stats.avg_rating,
        COALESCE(reviewee_stats.honor_score, 0),
        honor_lvl,
        category_stats,
        reviewee_stats.total_reviews,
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
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create triggers to automatically update rating summary
DROP TRIGGER IF EXISTS update_rating_summary_trigger ON reviews;
CREATE TRIGGER update_rating_summary_trigger
    AFTER INSERT OR UPDATE OR DELETE ON reviews
    FOR EACH ROW
    EXECUTE FUNCTION update_user_rating_summary();

-- Function to get trending users (most active/highest rated recently)
CREATE OR REPLACE FUNCTION get_trending_users(days_back INTEGER DEFAULT 30, result_limit INTEGER DEFAULT 10)
RETURNS TABLE (
    user_id UUID,
    total_reviews INTEGER,
    average_rating DECIMAL(3,2),
    honor_score INTEGER,
    honor_level VARCHAR(20),
    recent_reviews INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        urs.user_id,
        urs.total_reviews,
        urs.average_rating,
        urs.honor_score,
        urs.honor_level,
        COUNT(r.id)::INTEGER as recent_reviews
    FROM user_ratings_summary urs
    LEFT JOIN reviews r ON r.reviewee_id = urs.user_id 
        AND r.created_at > NOW() - (days_back || ' days')::INTERVAL
    WHERE urs.total_reviews >= 3
    GROUP BY urs.user_id, urs.total_reviews, urs.average_rating, urs.honor_score, urs.honor_level
    ORDER BY urs.average_rating DESC, urs.total_reviews DESC, recent_reviews DESC
    LIMIT result_limit;
END;
$$ LANGUAGE plpgsql;

-- Function to search reviews by text
CREATE OR REPLACE FUNCTION search_reviews(search_term TEXT, result_limit INTEGER DEFAULT 20)
RETURNS TABLE (
    id UUID,
    reviewer_id UUID,
    reviewee_id UUID,
    rating INTEGER,
    comment TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    rank REAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        r.id,
        r.reviewer_id,
        r.reviewee_id,
        r.rating,
        r.comment,
        r.created_at,
        ts_rank(to_tsvector('english', COALESCE(r.comment, '')), plainto_tsquery('english', search_term)) as rank
    FROM reviews r
    WHERE to_tsvector('english', COALESCE(r.comment, '')) @@ plainto_tsquery('english', search_term)
    ORDER BY rank DESC, r.created_at DESC
    LIMIT result_limit;
END;
$$ LANGUAGE plpgsql;

-- Add user_type column to auth.users if it doesn't exist (optional)
-- You may need to modify this based on your existing users table structure
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_schema = 'auth' 
        AND table_name = 'users' 
        AND column_name = 'user_type'
    ) THEN
        ALTER TABLE auth.users ADD COLUMN user_type VARCHAR(50) DEFAULT 'user';
    END IF;
END $$;

-- Create some sample honor levels and achievement types (optional)
CREATE TABLE IF NOT EXISTS achievement_types (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon VARCHAR(50),
    requirements JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(name)
);

-- Insert some default achievement types
INSERT INTO achievement_types (name, description, icon, requirements) VALUES
('First Review', 'Wrote your first review', '📝', '{"reviews_given": 1}'),
('Helpful Reviewer', 'Received 10 helpful votes on reviews', '👍', '{"helpful_votes": 10}'),
('Top Rated', 'Maintained 4.5+ rating with 10+ reviews', '⭐', '{"min_rating": 4.5, "min_reviews": 10}'),
('Trusted Member', 'Reached Gold honor level', '🥇', '{"honor_level": "Gold"}'),
('Community Champion', 'Reached Diamond honor level', '💎', '{"honor_level": "Diamond"}')
ON CONFLICT (name) DO NOTHING;

-- User achievements table
CREATE TABLE IF NOT EXISTS user_achievements (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    achievement_type_id UUID NOT NULL REFERENCES achievement_types(id) ON DELETE CASCADE,
    earned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, achievement_type_id)
);

-- Enable RLS for achievements
ALTER TABLE user_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE achievement_types ENABLE ROW LEVEL SECURITY;

-- Anyone can read achievement types
CREATE POLICY "Achievement types are viewable by everyone" ON achievement_types
    FOR SELECT USING (true);

-- Anyone can read user achievements
CREATE POLICY "User achievements are viewable by everyone" ON user_achievements
    FOR SELECT USING (true);

-- Create indexes for achievements
CREATE INDEX IF NOT EXISTS idx_user_achievements_user_id ON user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_user_achievements_earned_at ON user_achievements(earned_at DESC);

COMMENT ON TABLE reviews IS 'Stores user reviews and ratings';
COMMENT ON TABLE user_ratings_summary IS 'Cached summary of user ratings for performance';
COMMENT ON TABLE achievement_types IS 'Defines available achievement types';
COMMENT ON TABLE user_achievements IS 'Tracks user achievements';

-- You can now test the system by running some sample queries:
-- SELECT * FROM user_ratings_summary;
-- SELECT * FROM get_trending_users();
-- SELECT * FROM search_reviews('excellent service');