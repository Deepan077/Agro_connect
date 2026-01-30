-- ============================================
-- FIX REVIEWS RLS POLICY ISSUE
-- This script fixes the Row Level Security policy that's preventing review submissions
-- ============================================

-- The problem: user_ratings_summary RLS policy only allows service_role
-- The solution: Allow the trigger function to work by bypassing RLS for the function

-- First, let's fix the RLS policy for user_ratings_summary
DROP POLICY IF EXISTS "System can manage rating summaries" ON user_ratings_summary;

-- Create a new policy that allows both service_role and the update function
CREATE POLICY "System can manage rating summaries" ON user_ratings_summary
    FOR ALL USING (
        auth.role() = 'service_role' 
        OR current_setting('app.bypass_rls', true) = 'true'
    );

-- Alternative approach: Make the function SECURITY DEFINER and run as postgres
-- Update the function to set bypass flag
CREATE OR REPLACE FUNCTION update_user_rating_summary()
RETURNS TRIGGER AS $$
DECLARE
    reviewee_stats RECORD;
    category_stats JSONB;
    honor_lvl VARCHAR(20);
BEGIN
    -- Set bypass flag for RLS
    PERFORM set_config('app.bypass_rls', 'true', true);
    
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
    CASE 
        WHEN COALESCE(reviewee_stats.honor_score, 0) >= 800 THEN honor_lvl := 'Diamond';
        WHEN COALESCE(reviewee_stats.honor_score, 0) >= 600 THEN honor_lvl := 'Platinum';
        WHEN COALESCE(reviewee_stats.honor_score, 0) >= 400 THEN honor_lvl := 'Gold';
        WHEN COALESCE(reviewee_stats.honor_score, 0) >= 200 THEN honor_lvl := 'Silver';
        ELSE honor_lvl := 'Bronze';
    END CASE;
    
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
    
    -- Reset bypass flag
    PERFORM set_config('app.bypass_rls', 'false', true);
    
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Ensure the trigger exists
DROP TRIGGER IF EXISTS update_rating_summary_trigger ON reviews;
CREATE TRIGGER update_rating_summary_trigger
    AFTER INSERT OR UPDATE OR DELETE ON reviews
    FOR EACH ROW
    EXECUTE FUNCTION update_user_rating_summary();