import 'package:flutter/material.dart';
import '../models/review.dart';
import '../services/review_service.dart';
import 'review_form.dart';

class RatingWidget extends StatelessWidget {
  final String userId;
  final bool showDetails;
  final bool compact;
  final ReviewService? reviewService;

  const RatingWidget({
    super.key,
    required this.userId,
    this.showDetails = false,
    this.compact = false,
    this.reviewService,
  });

  @override
  Widget build(BuildContext context) {
    final service = reviewService ?? ReviewService();
    
    return FutureBuilder<UserRatingSummary?>(
      future: service.getUserRatingSummary(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingWidget();
        }

        final summary = snapshot.data;
        if (summary == null || summary.totalReviews == 0) {
          return _buildNoRatingWidget();
        }

        return compact ? _buildCompactRating(summary) : _buildFullRating(summary);
      },
    );
  }

  Widget _buildLoadingWidget() {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 4),
          const Text('...', style: TextStyle(fontSize: 12)),
        ],
      );
    }
    
    return const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  Widget _buildNoRatingWidget() {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_border, size: 14, color: Colors.grey[400]),
          const SizedBox(width: 2),
          Text('No reviews', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_border, size: 16, color: Colors.grey[400]),
            const SizedBox(width: 4),
            Text('No reviews yet', style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactRating(UserRatingSummary summary) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star, size: 14, color: Colors.amber),
        const SizedBox(width: 2),
        Text(
          summary.averageRating.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          '(${summary.totalReviews})',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildFullRating(UserRatingSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: 18, color: Colors.amber),
            const SizedBox(width: 4),
            Text(
              summary.averageRating.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'out of 5',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${summary.totalReviews} review${summary.totalReviews != 1 ? 's' : ''}',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        if (showDetails && summary.honorScore > 0) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _getHonorLevelColor(summary.honorLevel).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _getHonorLevelColor(summary.honorLevel).withOpacity(0.3),
              ),
            ),
            child: Text(
              summary.honorLevelDisplay,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _getHonorLevelColor(summary.honorLevel),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Color _getHonorLevelColor(String level) {
    switch (level.toLowerCase()) {
      case 'bronze': return Colors.brown;
      case 'silver': return Colors.grey[600]!;
      case 'gold': return Colors.amber[700]!;
      case 'platinum': return Colors.blue[700]!;
      case 'diamond': return Colors.purple[700]!;
      default: return Colors.grey[600]!;
    }
  }
}

class StarRating extends StatelessWidget {
  final double rating;
  final int starCount;
  final double size;
  final Color? color;
  final bool allowHalfRating;

  const StarRating({
    super.key,
    required this.rating,
    this.starCount = 5,
    this.size = 20,
    this.color,
    this.allowHalfRating = true,
  });

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? Colors.amber;
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(starCount, (index) {
        final double starRating = rating - index;
        
        if (starRating >= 1) {
          return Icon(Icons.star, size: size, color: starColor);
        } else if (allowHalfRating && starRating >= 0.5) {
          return Icon(Icons.star_half, size: size, color: starColor);
        } else {
          return Icon(Icons.star_border, size: size, color: starColor.withOpacity(0.3));
        }
      }),
    );
  }
}

class RatingButton extends StatelessWidget {
  final String userId;
  final String userName;
  final UserType? userType;
  final String? transactionId;
  final VoidCallback? onReviewSubmitted;

  const RatingButton({
    super.key,
    required this.userId,
    required this.userName,
    this.userType,
    this.transactionId,
    this.onReviewSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: ReviewService().canUserReview('current_user_id', userId), // Replace with actual current user ID
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        }

        final canReview = snapshot.data ?? false;
        
        if (!canReview) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, size: 12, color: Colors.green[600]),
                const SizedBox(width: 4),
                Text(
                  'Reviewed',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.green[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return InkWell(
          onTap: () => _showReviewDialog(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.rate_review, size: 12, color: Colors.blue[600]),
                const SizedBox(width: 4),
                Text(
                  'Review',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blue[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReviewDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ReviewForm(
        revieweeId: userId,
        revieweeName: userName,
        revieweeType: userType,
        reviewService: ReviewService(),
        transactionId: transactionId,
        onReviewSubmitted: onReviewSubmitted,
      ),
    );

    if (result == true && onReviewSubmitted != null) {
      onReviewSubmitted!();
    }
  }
}