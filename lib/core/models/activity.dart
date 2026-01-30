import 'package:flutter/material.dart';

/// Type of activity in the feed
enum ActivityType {
  jobPosted('job_posted', 'Job Posted', Icons.work, Colors.green),
  applicationSubmitted(
    'application_submitted',
    'Application Submitted',
    Icons.send,
    Colors.blue,
  ),
  applicationAccepted(
    'application_accepted',
    'Application Accepted',
    Icons.check_circle,
    Colors.green,
  ),
  applicationRejected(
    'application_rejected',
    'Application Rejected',
    Icons.cancel,
    Colors.red,
  ),
  statusUpdated(
    'status_updated',
    'Status Updated',
    Icons.update,
    Colors.orange,
  ),
  workerAvailable(
    'worker_available',
    'Worker Available',
    Icons.person_add,
    Colors.teal,
  ),
  equipmentAvailable(
    'equipment_available',
    'Equipment Available',
    Icons.agriculture,
    Colors.brown,
  ),
  marketplacePosting(
    'marketplace_posting',
    'Marketplace Posting',
    Icons.store,
    Colors.purple,
  ),
  userJoined('user_joined', 'User Joined', Icons.person_add_alt, Colors.indigo);

  const ActivityType(this.value, this.displayText, this.icon, this.color);

  final String value;
  final String displayText;
  final IconData icon;
  final Color color;

  static ActivityType fromString(String value) {
    return ActivityType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => ActivityType.statusUpdated,
    );
  }
}

/// Represents an activity item in the live feed
class ActivityItem {
  final String id;
  final ActivityType type;
  final String userId;
  final String userName;
  final String? userRole;
  final String? userLocation;

  // Activity content
  final String title;
  final String description;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;

  // Related entities
  final String? relatedJobId;
  final String? relatedApplicationId;
  final String? relatedPostId;

  // Navigation
  final String? routeName;
  final Map<String, dynamic>? routeParams;

  // Timing
  final DateTime createdAt;
  final bool isHighlighted;

  ActivityItem({
    required this.id,
    required this.type,
    required this.userId,
    required this.userName,
    this.userRole,
    this.userLocation,
    required this.title,
    required this.description,
    this.imageUrl,
    this.metadata,
    this.relatedJobId,
    this.relatedApplicationId,
    this.relatedPostId,
    this.routeName,
    this.routeParams,
    required this.createdAt,
    this.isHighlighted = false,
  });

  /// Creates an ActivityItem from a database map
  factory ActivityItem.fromMap(Map<String, dynamic> map) {
    return ActivityItem(
      id: map['id'] ?? '',
      type: ActivityType.fromString(map['type'] ?? 'status_updated'),
      userId: map['user_id'] ?? '',
      userName: map['user_name'] ?? '',
      userRole: map['user_role'],
      userLocation: map['user_location'],
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      imageUrl: map['image_url'],
      metadata:
          map['metadata'] != null
              ? Map<String, dynamic>.from(map['metadata'])
              : null,
      relatedJobId: map['related_job_id'],
      relatedApplicationId: map['related_application_id'],
      relatedPostId: map['related_post_id'],
      routeName: map['route_name'],
      routeParams:
          map['route_params'] != null
              ? Map<String, dynamic>.from(map['route_params'])
              : null,
      createdAt: DateTime.parse(map['created_at']),
      isHighlighted: map['is_highlighted'] ?? false,
    );
  }

  /// Converts the ActivityItem to a database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.value,
      'user_id': userId,
      'user_name': userName,
      'user_role': userRole,
      'user_location': userLocation,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'metadata': metadata,
      'related_job_id': relatedJobId,
      'related_application_id': relatedApplicationId,
      'related_post_id': relatedPostId,
      'route_name': routeName,
      'route_params': routeParams,
      'created_at': createdAt.toIso8601String(),
      'is_highlighted': isHighlighted,
    };
  }

  /// Returns time since activity was created
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  /// Returns a formatted date string
  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final activityDate = DateTime(
      createdAt.year,
      createdAt.month,
      createdAt.day,
    );

    if (activityDate == today) {
      return 'Today ${_formatTime(createdAt)}';
    } else if (activityDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${_formatTime(createdAt)}';
    } else if (now.difference(createdAt).inDays < 7) {
      final weekdays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      return '${weekdays[createdAt.weekday - 1]} ${_formatTime(createdAt)}';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }

  String _formatTime(DateTime time) {
    final hour =
        time.hour == 0 ? 12 : (time.hour > 12 ? time.hour - 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  String toString() {
    return 'ActivityItem{id: $id, type: ${type.displayText}, userName: $userName, title: $title}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ActivityItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Factory class for creating common activity types
class ActivityFactory {
  /// Creates an activity for a new job posting
  static ActivityItem createJobPostedActivity({
    required String farmerId,
    required String farmerName,
    required String farmerLocation,
    required String jobTitle,
    required String jobCategory,
    required String jobId,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.jobPosted,
      userId: farmerId,
      userName: farmerName,
      userRole: 'Farmer',
      userLocation: farmerLocation,
      title: 'New Job Posted',
      description:
          '$jobTitle • $jobCategory${farmerLocation.isNotEmpty ? ' • $farmerLocation' : ''}',
      routeName: '/job_details',
      routeParams: {'jobId': jobId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      metadata: {'jobTitle': jobTitle, 'jobCategory': jobCategory},
    );
  }

  /// Creates an activity for a job application
  static ActivityItem createApplicationActivity({
    required String workerId,
    required String workerName,
    required String workerLocation,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.applicationSubmitted,
      userId: workerId,
      userName: workerName,
      userRole: 'Worker',
      userLocation: workerLocation,
      title: 'Job Application Submitted',
      description:
          '$workerName applied for $jobTitle${workerLocation.isNotEmpty ? ' from $workerLocation' : ''}',
      routeName: '/application_details',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
      metadata: {'jobTitle': jobTitle},
    );
  }

  /// Creates an activity for application status change
  static ActivityItem createStatusUpdateActivity({
    required String userId,
    required String userName,
    required String userRole,
    required String jobTitle,
    required String status,
    required String applicationId,
    required String jobId,
  }) {
    final isAccepted = status.toLowerCase() == 'accepted';

    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type:
          isAccepted
              ? ActivityType.applicationAccepted
              : ActivityType.applicationRejected,
      userId: userId,
      userName: userName,
      userRole: userRole,
      title: isAccepted ? 'Application Accepted! 🎉' : 'Application Updated',
      description: '$userName\'s application for $jobTitle was $status',
      routeName: '/application_details',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
      isHighlighted: isAccepted,
      metadata: {'jobTitle': jobTitle, 'status': status},
    );
  }

  /// Creates an activity for worker availability update
  static ActivityItem createWorkerAvailableActivity({
    required String workerId,
    required String workerName,
    required String location,
    required String availability,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.workerAvailable,
      userId: workerId,
      userName: workerName,
      userRole: 'Worker',
      userLocation: location,
      title: 'Worker Available',
      description:
          '$workerName is now $availability${location.isNotEmpty ? ' in $location' : ''}',
      routeName: '/worker_profile',
      routeParams: {'workerId': workerId},
      createdAt: DateTime.now(),
      metadata: {'availability': availability},
    );
  }

  /// Creates an activity for equipment availability
  static ActivityItem createEquipmentAvailableActivity({
    required String ownerId,
    required String ownerName,
    required String location,
    required String equipmentType,
    required String equipmentId,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.equipmentAvailable,
      userId: ownerId,
      userName: ownerName,
      userRole: 'Equipment Owner',
      userLocation: location,
      title: 'Equipment Available',
      description:
          '$equipmentType available for rent${location.isNotEmpty ? ' in $location' : ''}',
      routeName: '/equipment_details',
      routeParams: {'equipmentId': equipmentId},
      createdAt: DateTime.now(),
      relatedPostId: equipmentId,
      metadata: {'equipmentType': equipmentType},
    );
  }

  /// Creates an activity for marketplace posting
  static ActivityItem createMarketplaceActivity({
    required String sellerId,
    required String sellerName,
    required String location,
    required String productName,
    required String category,
    required String postId,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.marketplacePosting,
      userId: sellerId,
      userName: sellerName,
      userRole: 'Seller',
      userLocation: location,
      title: 'New Product Listed',
      description:
          '$productName • $category${location.isNotEmpty ? ' • $location' : ''}',
      routeName: '/product_details',
      routeParams: {'postId': postId},
      createdAt: DateTime.now(),
      relatedPostId: postId,
      metadata: {'productName': productName, 'category': category},
    );
  }

  /// Creates an activity for new user registration
  static ActivityItem createUserJoinedActivity({
    required String userId,
    required String userName,
    required String userRole,
    required String location,
  }) {
    return ActivityItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: ActivityType.userJoined,
      userId: userId,
      userName: userName,
      userRole: userRole,
      userLocation: location,
      title: 'New Member Joined',
      description:
          '$userName joined as $userRole${location.isNotEmpty ? ' from $location' : ''}',
      routeName: '/user_profile',
      routeParams: {'userId': userId},
      createdAt: DateTime.now(),
      metadata: {'joinDate': DateTime.now().toIso8601String()},
    );
  }
}

/// Statistics for activity feed
class ActivityStats {
  final int totalActivities;
  final int todayActivities;
  final int thisWeekActivities;
  final Map<ActivityType, int> typeCount;
  final DateTime? lastActivityDate;
  final List<String> mostActiveUsers;

  ActivityStats({
    this.totalActivities = 0,
    this.todayActivities = 0,
    this.thisWeekActivities = 0,
    this.typeCount = const {},
    this.lastActivityDate,
    this.mostActiveUsers = const [],
  });

  /// Creates stats from a list of activities
  factory ActivityStats.fromActivities(List<ActivityItem> activities) {
    if (activities.isEmpty) {
      return ActivityStats();
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekAgo = now.subtract(const Duration(days: 7));

    final todayCount =
        activities.where((a) {
          final aDate = DateTime(
            a.createdAt.year,
            a.createdAt.month,
            a.createdAt.day,
          );
          return aDate == today;
        }).length;

    final weekCount =
        activities.where((a) => a.createdAt.isAfter(weekAgo)).length;

    final Map<ActivityType, int> typeCount = {};
    final Map<String, int> userCount = {};

    for (final activity in activities) {
      typeCount[activity.type] = (typeCount[activity.type] ?? 0) + 1;
      userCount[activity.userName] = (userCount[activity.userName] ?? 0) + 1;
    }

    final mostActive =
        userCount.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value))
          ..take(5);

    final lastDate = activities
        .map((a) => a.createdAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return ActivityStats(
      totalActivities: activities.length,
      todayActivities: todayCount,
      thisWeekActivities: weekCount,
      typeCount: typeCount,
      lastActivityDate: lastDate,
      mostActiveUsers: mostActive.map((e) => e.key).toList(),
    );
  }

  /// Returns whether there's been recent activity
  bool get hasRecentActivity => todayActivities > 0;

  /// Returns the most active activity type
  ActivityType? get mostActiveType {
    if (typeCount.isEmpty) return null;
    return typeCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }
}
