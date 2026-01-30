class Review {
  final String id;
  final String reviewerId;
  final String revieweeId;
  final int rating;
  final Map<String, double>? categoryRatings;
  final String? comment;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? transactionId;
  final String reviewerName;
  final String? reviewerAvatarUrl;
  final String revieweeName;
  final String reviewerType; // farmer, buyer, worker, etc.
  final String revieweeType;

  Review({
    required this.id,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    this.categoryRatings,
    this.comment,
    this.isVerified = false,
    DateTime? createdAt,
    this.updatedAt,
    this.transactionId,
    required this.reviewerName,
    this.reviewerAvatarUrl,
    required this.revieweeName,
    required this.reviewerType,
    required this.revieweeType,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'reviewer_id': reviewerId,
        'reviewee_id': revieweeId,
        'rating': rating,
        'category_ratings': categoryRatings,
        'comment': comment,
        'is_verified': isVerified,
        'transaction_id': transactionId,
        'reviewer_type': reviewerType,
        'reviewee_type': revieweeType,
      };

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] ?? '',
        reviewerId: json['reviewer_id'] ?? '',
        revieweeId: json['reviewee_id'] ?? '',
        rating: (json['rating'] as num?)?.toInt() ?? 0,
        categoryRatings: json['category_ratings'] != null
            ? Map<String, double>.from(
                (json['category_ratings'] as Map).map(
                  (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
                ),
              )
            : null,
        comment: json['comment'],
        isVerified: json['is_verified'] ?? false,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'])
            : DateTime.now(),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'])
            : null,
        transactionId: json['transaction_id'],
        reviewerName: json['reviewer']?['name'] ?? json['reviewer_name'] ?? 'Unknown',
        reviewerAvatarUrl: json['reviewer']?['avatar_url'] ?? json['reviewer_avatar_url'],
        revieweeName: json['reviewee']?['name'] ?? json['reviewee_name'] ?? 'Unknown',
        reviewerType: json['reviewer_type'] ?? 'user',
        revieweeType: json['reviewee_type'] ?? 'user',
      );

  Review copyWith({
    String? id,
    String? reviewerId,
    String? revieweeId,
    int? rating,
    Map<String, double>? categoryRatings,
    String? comment,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? transactionId,
    String? reviewerName,
    String? reviewerAvatarUrl,
    String? revieweeName,
    String? reviewerType,
    String? revieweeType,
  }) {
    return Review(
      id: id ?? this.id,
      reviewerId: reviewerId ?? this.reviewerId,
      revieweeId: revieweeId ?? this.revieweeId,
      rating: rating ?? this.rating,
      categoryRatings: categoryRatings ?? this.categoryRatings,
      comment: comment ?? this.comment,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      transactionId: transactionId ?? this.transactionId,
      reviewerName: reviewerName ?? this.reviewerName,
      reviewerAvatarUrl: reviewerAvatarUrl ?? this.reviewerAvatarUrl,
      revieweeName: revieweeName ?? this.revieweeName,
      reviewerType: reviewerType ?? this.reviewerType,
      revieweeType: revieweeType ?? this.revieweeType,
    );
  }
}

class UserRatingSummary {
  final String userId;
  final int totalReviews;
  final double averageRating;
  final int honorScore;
  final String honorLevel;
  final DateTime updatedAt;
  final Map<String, double>? categoryAverages;
  final List<String>? topStrengths;
  final int totalInteractions;

  UserRatingSummary({
    required this.userId,
    required this.totalReviews,
    required this.averageRating,
    required this.honorScore,
    required this.honorLevel,
    required this.updatedAt,
    this.categoryAverages,
    this.topStrengths,
    this.totalInteractions = 0,
  });

  factory UserRatingSummary.fromJson(Map<String, dynamic> json) =>
      UserRatingSummary(
        userId: json['user_id'] ?? '',
        totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
        averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
        honorScore: (json['honor_score'] as num?)?.toInt() ?? 0,
        honorLevel: json['honor_level'] ?? 'Bronze',
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'])
            : DateTime.now(),
        categoryAverages: json['category_averages'] != null
            ? Map<String, double>.from(
                (json['category_averages'] as Map).map(
                  (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
                ),
              )
            : null,
        topStrengths: json['top_strengths'] != null
            ? List<String>.from(json['top_strengths'])
            : null,
        totalInteractions: (json['total_interactions'] as num?)?.toInt() ?? 0,
      );

  String get honorLevelDisplay {
    switch (honorLevel.toLowerCase()) {
      case 'bronze':
        return '🥉 Bronze';
      case 'silver':
        return '🥈 Silver';
      case 'gold':
        return '🥇 Gold';
      case 'platinum':
        return '💎 Platinum';
      case 'diamond':
        return '💠 Diamond';
      default:
        return '🥉 Bronze';
    }
  }
}

enum UserType {
  farmer,
  buyer,
  worker,
  serviceProvider,
  expert,
  deliveryPersonnel,
}

extension UserTypeExtension on UserType {
  String get name {
    switch (this) {
      case UserType.farmer:
        return 'Farmer';
      case UserType.buyer:
        return 'Buyer';
      case UserType.worker:
        return 'Worker';
      case UserType.serviceProvider:
        return 'Service Provider';
      case UserType.expert:
        return 'Expert';
      case UserType.deliveryPersonnel:
        return 'Delivery Personnel';
    }
  }

  List<String> get reviewCategories {
    switch (this) {
      case UserType.farmer:
        return ['Product Quality', 'Delivery', 'Communication', 'Packaging', 'Pricing'];
      case UserType.buyer:
        return ['Payment Reliability', 'Communication', 'Punctuality', 'Professionalism'];
      case UserType.worker:
        return ['Work Quality', 'Reliability', 'Skill Level', 'Communication', 'Safety'];
      case UserType.serviceProvider:
        return ['Service Quality', 'Equipment', 'Timeliness', 'Expertise', 'Value'];
      case UserType.expert:
        return ['Knowledge', 'Advice Quality', 'Communication', 'Problem Solving', 'Follow-up'];
      case UserType.deliveryPersonnel:
        return ['Delivery Speed', 'Product Handling', 'Communication', 'Professionalism'];
    }
  }

  String get icon {
    switch (this) {
      case UserType.farmer:
        return '🌾';
      case UserType.buyer:
        return '🛒';
      case UserType.worker:
        return '👷';
      case UserType.serviceProvider:
        return '🚜';
      case UserType.expert:
        return '👨‍🔬';
      case UserType.deliveryPersonnel:
        return '🚛';
    }
  }
}
