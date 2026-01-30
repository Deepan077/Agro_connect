import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/review.dart';

class ReviewService {
  final SupabaseClient _client = Supabase.instance.client;

  // Submit a new review
  Future<void> submitReview(Review review) async {
    try {
      // Get current user
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get current user's details from users table
      final userResponse = await _client
          .from('users')
          .select('role, name')
          .eq('id', user.id)
          .single();

      // Create the review data for database insertion
      final reviewData = {
        'id': review.id,
        'reviewer_id': user.id,
        'reviewee_id': review.revieweeId,
        'rating': review.rating,
        'category_ratings': review.categoryRatings,
        'comment': review.comment,
        'is_verified': review.isVerified,
        'transaction_id': review.transactionId,
        'reviewer_type': userResponse['role'] ?? 'user',
        'reviewee_type': review.revieweeType,
        'created_at': DateTime.now().toIso8601String(),
      };

      await _client
          .from('reviews')
          .insert(reviewData);

      print('Review submitted successfully');
    } catch (e) {
      print('Error submitting review: $e');
      throw Exception('Error submitting review: $e');
    }
  }

  // Get reviews for a specific user (as reviewee)
  Future<List<Review>> getReviewsForUser(String userId, {int limit = 10, int offset = 0}) async {
    try {
      final response = await _client
          .from('reviews')
          .select('''
            *,
            reviewer:users!reviewer_id(id, name, role),
            reviewee:users!reviewee_id(id, name, role)
          ''')
          .eq('reviewee_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return response.map((json) => Review.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching reviews: $e');
      throw Exception('Error fetching reviews: $e');
    }
  }

  // Get user's rating summary
  Future<UserRatingSummary?> getUserRatingSummary(String userId) async {
    try {
      final response = await _client
          .from('user_ratings_summary')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        // Return default summary if none exists
        return UserRatingSummary(
          userId: userId,
          totalReviews: 0,
          averageRating: 0.0,
          honorScore: 0,
          honorLevel: 'Bronze',
          updatedAt: DateTime.now(),
        );
      }
      return UserRatingSummary.fromJson(response);
    } catch (e) {
      print('Error fetching rating summary: $e');
      // Return default summary on error
      return UserRatingSummary(
        userId: userId,
        totalReviews: 0,
        averageRating: 0.0,
        honorScore: 0,
        honorLevel: 'Bronze',
        updatedAt: DateTime.now(),
      );
    }
  }

  // Check if user can review another user (hasn't reviewed them yet)
  Future<bool> canUserReview(String reviewerId, String revieweeId) async {
    try {
      if (reviewerId == revieweeId) return false; // Can't review yourself

      final response = await _client
          .from('reviews')
          .select('id')
          .eq('reviewer_id', reviewerId)
          .eq('reviewee_id', revieweeId)
          .maybeSingle();

      return response == null; // Can review if no existing review
    } catch (e) {
      print('Error checking review eligibility: $e');
      return false;
    }
  }

  // Get reviews by a specific user (as reviewer)
  Future<List<Review>> getReviewsByUser(String userId) async {
    try {
      final response = await _client
          .from('reviews')
          .select('''
            *,
            reviewer:users!reviewer_id(id, name, role),
            reviewee:users!reviewee_id(id, name, role)
          ''')
          .eq('reviewer_id', userId)
          .order('created_at', ascending: false);

      return response.map((json) => Review.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching user reviews: $e');
      throw Exception('Error fetching user reviews: $e');
    }
  }

  // Get all reviews (for admin/moderation purposes)
  Future<List<Review>> getAllReviews({int limit = 50, int offset = 0}) async {
    try {
      final response = await _client
          .from('reviews')
          .select('''
            *,
            reviewer:users!reviewer_id(id, name, role),
            reviewee:users!reviewee_id(id, name, role)
          ''')
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return response.map((json) => Review.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching all reviews: $e');
      throw Exception('Error fetching all reviews: $e');
    }
  }

  // Update review (for moderation)
  Future<void> updateReview(String reviewId, Map<String, dynamic> updates) async {
    try {
      await _client
          .from('reviews')
          .update(updates)
          .eq('id', reviewId);
    } catch (e) {
      print('Error updating review: $e');
      throw Exception('Error updating review: $e');
    }
  }

  // Delete review (for moderation)
  Future<void> deleteReview(String reviewId) async {
    try {
      await _client
          .from('reviews')
          .delete()
          .eq('id', reviewId);
    } catch (e) {
      print('Error deleting review: $e');
      throw Exception('Error deleting review: $e');
    }
  }

  // Get trending users (highest rated recently)
  Future<List<UserRatingSummary>> getTrendingUsers({int limit = 10}) async {
    try {
      final response = await _client
          .from('user_ratings_summary')
          .select()
          .gte('total_reviews', 3) // Minimum 3 reviews
          .order('average_rating', ascending: false)
          .order('total_reviews', ascending: false)
          .limit(limit);

      return response.map((json) => UserRatingSummary.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching trending users: $e');
      return [];
    }
  }

  // Get user type based on user ID (you'll need to implement this based on your users table)
  Future<UserType?> getUserType(String userId) async {
    try {
      final response = await _client
          .from('users')
          .select('user_type')
          .eq('id', userId)
          .maybeSingle();

      if (response == null || response['user_type'] == null) return null;

      switch (response['user_type'].toString().toLowerCase()) {
        case 'farmer':
          return UserType.farmer;
        case 'buyer':
          return UserType.buyer;
        case 'worker':
          return UserType.worker;
        case 'service_provider':
          return UserType.serviceProvider;
        case 'expert':
          return UserType.expert;
        case 'delivery_personnel':
          return UserType.deliveryPersonnel;
        default:
          return UserType.buyer; // Default fallback
      }
    } catch (e) {
      print('Error getting user type: $e');
      return UserType.buyer; // Default fallback
    }
  }

  // Calculate honor score based on reviews and other factors
  Future<int> calculateHonorScore(String userId) async {
    try {
      final reviews = await getReviewsForUser(userId);
      if (reviews.isEmpty) return 0;

      double avgRating = reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
      int totalReviews = reviews.length;
      
      // Base score calculation
      int baseScore = ((avgRating - 1) * 250).round(); // 0-1000 scale from 1-5 rating
      
      // Bonus for number of reviews
      int reviewBonus = (totalReviews * 10).clamp(0, 200);
      
      // Bonus for recent activity (reviews in last 30 days)
      int recentReviews = reviews.where((r) => 
        DateTime.now().difference(r.createdAt).inDays <= 30
      ).length;
      int activityBonus = (recentReviews * 20).clamp(0, 100);

      return (baseScore + reviewBonus + activityBonus).clamp(0, 1000);
    } catch (e) {
      print('Error calculating honor score: $e');
      return 0;
    }
  }

  // Update honor level based on score
  String getHonorLevel(int score) {
    if (score >= 800) return 'Diamond';
    if (score >= 600) return 'Platinum';
    if (score >= 400) return 'Gold';
    if (score >= 200) return 'Silver';
    return 'Bronze';
  }

  // Search reviews by keyword
  Future<List<Review>> searchReviews(String keyword, {int limit = 20}) async {
    try {
      final response = await _client
          .from('reviews')
          .select('''
            *,
            reviewer:users!reviewer_id(id, name, role),
            reviewee:users!reviewee_id(id, name, role)
          ''')
          .textSearch('comment', keyword)
          .order('created_at', ascending: false)
          .limit(limit);

      return response.map((json) => Review.fromJson(json)).toList();
    } catch (e) {
      print('Error searching reviews: $e');
      return [];
    }
  }
}