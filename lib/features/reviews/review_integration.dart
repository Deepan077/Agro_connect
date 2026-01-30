import 'package:flutter/material.dart';
import 'models/review.dart';
import 'services/review_service.dart';
import 'screens/reviews_screen.dart';
import 'widgets/rating_widget.dart';
import 'widgets/review_form.dart';
import '../../core/enums/user_role.dart';

/// Helper class to integrate reviews into existing screens
class ReviewIntegration {
  static final ReviewService _reviewService = ReviewService();

  /// Convert UserRole to UserType
  static UserType? getUserTypeFromRole(UserRole role) {
    switch (role) {
      case UserRole.farmer:
        return UserType.farmer;
      case UserRole.worker:
        return UserType.worker;
      case UserRole.equipmentHolder:
        return UserType.serviceProvider;
      case UserRole.shopOwner:
        return UserType.serviceProvider;
      case UserRole.buyer:
        return UserType.buyer;
    }
  }

  /// Show reviews screen for a user
  static void showUserReviews(
    BuildContext context, {
    required String userId,
    required String userName,
    UserType? userType,
    bool canWriteReview = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReviewsScreen(
          userId: userId,
          userName: userName,
          userType: userType,
          canWriteReview: canWriteReview,
        ),
      ),
    );
  }

  /// Show review form dialog
  static Future<bool?> showReviewForm(
    BuildContext context, {
    required String revieweeId,
    required String revieweeName,
    UserType? revieweeType,
    String? transactionId,
    VoidCallback? onReviewSubmitted,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => ReviewForm(
        revieweeId: revieweeId,
        revieweeName: revieweeName,
        revieweeType: revieweeType,
        reviewService: _reviewService,
        transactionId: transactionId,
        onReviewSubmitted: onReviewSubmitted,
      ),
    );
  }

  /// Get a compact rating widget for lists
  static Widget buildCompactRating(String userId) {
    return RatingWidget(
      userId: userId,
      compact: true,
      reviewService: _reviewService,
    );
  }

  /// Get a full rating widget for profile pages
  static Widget buildFullRating(String userId, {bool showDetails = false}) {
    return RatingWidget(
      userId: userId,
      showDetails: showDetails,
      reviewService: _reviewService,
    );
  }

  /// Get a rating button that checks eligibility and shows form
  static Widget buildRatingButton({
    required String userId,
    required String userName,
    UserType? userType,
    String? transactionId,
    VoidCallback? onReviewSubmitted,
  }) {
    return RatingButton(
      userId: userId,
      userName: userName,
      userType: userType,
      transactionId: transactionId,
      onReviewSubmitted: onReviewSubmitted,
    );
  }

  /// Add review functionality to user profile cards
  static Widget buildProfileCard({
    required String userId,
    required String userName,
    String? avatarUrl,
    UserType? userType,
    String? description,
    VoidCallback? onTap,
    bool showReviewButton = true,
    bool showRating = true,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundImage: avatarUrl != null 
                        ? NetworkImage(avatarUrl) 
                        : null,
                    backgroundColor: Colors.grey[200],
                    child: avatarUrl == null 
                        ? Text(
                            userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (userType != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.blue[200]!),
                                ),
                                child: Text(
                                  '${userType.icon} ${userType.name}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.blue[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (showRating) ...[
                    Expanded(child: buildCompactRating(userId)),
                    const SizedBox(width: 8),
                  ],
                  if (showReviewButton)
                    buildRatingButton(
                      userId: userId,
                      userName: userName,
                      userType: userType,
                    ),
                  const SizedBox(width: 8),
                  Builder(
                    builder: (context) => InkWell(
                      onTap: () => showUserReviews(
                        context,
                        userId: userId,
                        userName: userName,
                        userType: userType,
                        canWriteReview: true,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.reviews, size: 12, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              'Reviews',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build a list tile with integrated reviews
  static Widget buildUserListTile({
    required String userId,
    required String userName,
    String? avatarUrl,
    UserType? userType,
    String? subtitle,
    VoidCallback? onTap,
    bool showRating = true,
    bool showReviewButton = true,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
          backgroundColor: Colors.grey[200],
          child: avatarUrl == null 
              ? Text(userName.isNotEmpty ? userName[0].toUpperCase() : '?')
              : null,
        ),
        title: Row(
          children: [
            Expanded(child: Text(userName)),
            if (userType != null)
              Text(
                userType.icon,
                style: const TextStyle(fontSize: 16),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (subtitle != null) Text(subtitle),
            if (showRating) 
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: buildCompactRating(userId),
              ),
          ],
        ),
        trailing: showReviewButton 
            ? buildRatingButton(
                userId: userId,
                userName: userName,
                userType: userType,
              )
            : null,
        onTap: onTap,
      ),
    );
  }

  /// Get user type from string
  static UserType? getUserTypeFromString(String? typeString) {
    if (typeString == null) return null;
    
    switch (typeString.toLowerCase()) {
      case 'farmer':
        return UserType.farmer;
      case 'buyer':
        return UserType.buyer;
      case 'worker':
        return UserType.worker;
      case 'service_provider':
      case 'serviceprovider':
        return UserType.serviceProvider;
      case 'expert':
        return UserType.expert;
      case 'delivery_personnel':
      case 'deliverypersonnel':
        return UserType.deliveryPersonnel;
      default:
        return UserType.buyer;
    }
  }

  /// Show a bottom sheet with quick review options
  static void showQuickReviewSheet(
    BuildContext context, {
    required String userId,
    required String userName,
    UserType? userType,
    String? transactionId,
    VoidCallback? onReviewSubmitted,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    userType?.icon ?? '👤',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rate your experience',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'with $userName',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    showReviewForm(
                      context,
                      revieweeId: userId,
                      revieweeName: userName,
                      revieweeType: userType,
                      transactionId: transactionId,
                      onReviewSubmitted: onReviewSubmitted,
                    );
                  },
                  icon: const Icon(Icons.rate_review),
                  label: const Text('Write Detailed Review'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    showUserReviews(
                      context,
                      userId: userId,
                      userName: userName,
                      userType: userType,
                      canWriteReview: true,
                    );
                  },
                  icon: const Icon(Icons.reviews),
                  label: const Text('View All Reviews'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}