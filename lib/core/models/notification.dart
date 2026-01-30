import 'package:flutter/material.dart';

/// Type of notification
enum NotificationType {
  jobApplication('job_application', 'Job Application', Icons.work, Colors.blue),
  statusUpdate('status_update', 'Status Update', Icons.update, Colors.orange),
  newJob('new_job', 'New Job Posted', Icons.post_add, Colors.green),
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
  interview('interview', 'Interview Scheduled', Icons.event, Colors.purple),
  payment('payment', 'Payment Update', Icons.payments, Colors.teal),
  reminder('reminder', 'Reminder', Icons.notification_important, Colors.amber),
  system('system', 'System Update', Icons.settings, Colors.grey);

  const NotificationType(this.value, this.displayText, this.icon, this.color);

  final String value;
  final String displayText;
  final IconData icon;
  final Color color;

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationType.system,
    );
  }
}

/// Priority level for notifications
enum NotificationPriority {
  low('low', 'Low', Colors.grey),
  normal('normal', 'Normal', Colors.blue),
  high('high', 'High', Colors.orange),
  urgent('urgent', 'Urgent', Colors.red);

  const NotificationPriority(this.value, this.displayText, this.color);

  final String value;
  final String displayText;
  final Color color;

  static NotificationPriority fromString(String value) {
    return NotificationPriority.values.firstWhere(
      (priority) => priority.value == value,
      orElse: () => NotificationPriority.normal,
    );
  }
}

/// Represents a notification in the system
class AppNotification {
  final String id;
  final String userId;
  final NotificationType type;
  final NotificationPriority priority;

  // Content
  final String title;
  final String message;
  final String? imageUrl;
  final Map<String, dynamic>? data; // Additional data for actions

  // Navigation
  final String? routeName;
  final Map<String, dynamic>? routeParams;

  // Status
  final bool isRead;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime? readAt;
  final DateTime? expiresAt;

  // Related entities
  final String? relatedJobId;
  final String? relatedApplicationId;
  final String? relatedUserId;

  AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    this.priority = NotificationPriority.normal,
    required this.title,
    required this.message,
    this.imageUrl,
    this.data,
    this.routeName,
    this.routeParams,
    this.isRead = false,
    this.isArchived = false,
    required this.createdAt,
    this.readAt,
    this.expiresAt,
    this.relatedJobId,
    this.relatedApplicationId,
    this.relatedUserId,
  });

  /// Creates an AppNotification from a database map
  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      type: NotificationType.fromString(map['type'] ?? 'system'),
      priority: NotificationPriority.fromString(map['priority'] ?? 'normal'),
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      imageUrl: map['image_url'],
      data: map['data'] != null ? Map<String, dynamic>.from(map['data']) : null,
      routeName: map['route_name'],
      routeParams:
          map['route_params'] != null
              ? Map<String, dynamic>.from(map['route_params'])
              : null,
      isRead: map['is_read'] ?? false,
      isArchived: map['is_archived'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
      readAt: map['read_at'] != null ? DateTime.parse(map['read_at']) : null,
      expiresAt:
          map['expires_at'] != null ? DateTime.parse(map['expires_at']) : null,
      relatedJobId: map['related_job_id'],
      relatedApplicationId: map['related_application_id'],
      relatedUserId: map['related_user_id'],
    );
  }

  /// Converts the AppNotification to a database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'type': type.value,
      'priority': priority.value,
      'title': title,
      'message': message,
      'image_url': imageUrl,
      'data': data,
      'route_name': routeName,
      'route_params': routeParams,
      'is_read': isRead,
      'is_archived': isArchived,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'related_job_id': relatedJobId,
      'related_application_id': relatedApplicationId,
      'related_user_id': relatedUserId,
    };
  }

  /// Creates a copy of this notification with updated fields
  AppNotification copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    NotificationPriority? priority,
    String? title,
    String? message,
    String? imageUrl,
    Map<String, dynamic>? data,
    String? routeName,
    Map<String, dynamic>? routeParams,
    bool? isRead,
    bool? isArchived,
    DateTime? createdAt,
    DateTime? readAt,
    DateTime? expiresAt,
    String? relatedJobId,
    String? relatedApplicationId,
    String? relatedUserId,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      title: title ?? this.title,
      message: message ?? this.message,
      imageUrl: imageUrl ?? this.imageUrl,
      data: data ?? this.data,
      routeName: routeName ?? this.routeName,
      routeParams: routeParams ?? this.routeParams,
      isRead: isRead ?? this.isRead,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      expiresAt: expiresAt ?? this.expiresAt,
      relatedJobId: relatedJobId ?? this.relatedJobId,
      relatedApplicationId: relatedApplicationId ?? this.relatedApplicationId,
      relatedUserId: relatedUserId ?? this.relatedUserId,
    );
  }

  /// Returns whether this notification has expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Returns time since notification was created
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
    final notificationDate = DateTime(
      createdAt.year,
      createdAt.month,
      createdAt.day,
    );

    if (notificationDate == today) {
      return 'Today ${_formatTime(createdAt)}';
    } else if (notificationDate == today.subtract(const Duration(days: 1))) {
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
    return 'AppNotification{id: $id, type: ${type.displayText}, title: $title, isRead: $isRead}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppNotification && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Factory class for creating common notification types
class NotificationFactory {
  /// Creates a notification for a new job application
  static AppNotification createJobApplicationNotification({
    required String farmerId,
    required String workerName,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: farmerId,
      type: NotificationType.jobApplication,
      priority: NotificationPriority.high,
      title: 'New Job Application',
      message: '$workerName applied for your job: $jobTitle',
      routeName: '/application_details',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
    );
  }

  /// Creates a notification for application status update
  static AppNotification createStatusUpdateNotification({
    required String workerId,
    required String status,
    required String jobTitle,
    required String applicationId,
    required String jobId,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: workerId,
      type: NotificationType.statusUpdate,
      priority:
          status == 'accepted'
              ? NotificationPriority.high
              : NotificationPriority.normal,
      title: 'Application Status Updated',
      message: 'Your application for $jobTitle has been $status',
      routeName: '/my_applications',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
    );
  }

  /// Creates a notification for a new job posting
  static AppNotification createNewJobNotification({
    required String workerId,
    required String jobTitle,
    required String location,
    required String jobId,
    required String category,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: workerId,
      type: NotificationType.newJob,
      priority: NotificationPriority.normal,
      title: 'New Job Available',
      message: '$jobTitle in $location - $category',
      routeName: '/job_details',
      routeParams: {'jobId': jobId},
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(
        const Duration(days: 7),
      ), // Jobs expire after 7 days
      relatedJobId: jobId,
    );
  }

  /// Creates a notification for application acceptance
  static AppNotification createApplicationAcceptedNotification({
    required String workerId,
    required String jobTitle,
    required String farmerName,
    required String applicationId,
    required String jobId,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: workerId,
      type: NotificationType.applicationAccepted,
      priority: NotificationPriority.high,
      title: '🎉 Application Accepted!',
      message:
          'Congratulations! $farmerName accepted your application for $jobTitle',
      routeName: '/application_details',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
    );
  }

  /// Creates a notification for application rejection
  static AppNotification createApplicationRejectedNotification({
    required String workerId,
    required String jobTitle,
    required String applicationId,
    required String jobId,
    String? reason,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: workerId,
      type: NotificationType.applicationRejected,
      priority: NotificationPriority.normal,
      title: 'Application Update',
      message:
          'Your application for $jobTitle was not selected${reason != null ? ': $reason' : ''}',
      routeName: '/my_applications',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
    );
  }

  /// Creates a notification for interview scheduling
  static AppNotification createInterviewNotification({
    required String workerId,
    required String jobTitle,
    required String farmerName,
    required DateTime interviewDate,
    required String applicationId,
    required String jobId,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: workerId,
      type: NotificationType.interview,
      priority: NotificationPriority.high,
      title: 'Interview Scheduled',
      message:
          '$farmerName scheduled an interview for $jobTitle on ${_formatDate(interviewDate)}',
      routeName: '/application_details',
      routeParams: {'applicationId': applicationId},
      createdAt: DateTime.now(),
      relatedJobId: jobId,
      relatedApplicationId: applicationId,
      data: {'interviewDate': interviewDate.toIso8601String()},
    );
  }

  /// Creates a reminder notification
  static AppNotification createReminderNotification({
    required String userId,
    required String title,
    required String message,
    String? routeName,
    Map<String, dynamic>? routeParams,
  }) {
    return AppNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      type: NotificationType.reminder,
      priority: NotificationPriority.normal,
      title: title,
      message: message,
      routeName: routeName,
      routeParams: routeParams,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(
        const Duration(days: 1),
      ), // Reminders expire after 1 day
    );
  }

  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

/// Summary statistics for notifications
class NotificationStats {
  final int totalNotifications;
  final int unreadNotifications;
  final int todayNotifications;
  final int urgentNotifications;
  final Map<NotificationType, int> typeCount;
  final DateTime? lastNotificationDate;

  NotificationStats({
    this.totalNotifications = 0,
    this.unreadNotifications = 0,
    this.todayNotifications = 0,
    this.urgentNotifications = 0,
    this.typeCount = const {},
    this.lastNotificationDate,
  });

  /// Creates stats from a list of notifications
  factory NotificationStats.fromNotifications(
    List<AppNotification> notifications,
  ) {
    if (notifications.isEmpty) {
      return NotificationStats();
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final unread = notifications.where((n) => !n.isRead).length;
    final todayCount =
        notifications.where((n) {
          final nDate = DateTime(
            n.createdAt.year,
            n.createdAt.month,
            n.createdAt.day,
          );
          return nDate == today;
        }).length;
    final urgent =
        notifications
            .where((n) => n.priority == NotificationPriority.urgent)
            .length;

    final Map<NotificationType, int> typeCount = {};
    for (final notification in notifications) {
      typeCount[notification.type] = (typeCount[notification.type] ?? 0) + 1;
    }

    final lastDate = notifications
        .map((n) => n.createdAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return NotificationStats(
      totalNotifications: notifications.length,
      unreadNotifications: unread,
      todayNotifications: todayCount,
      urgentNotifications: urgent,
      typeCount: typeCount,
      lastNotificationDate: lastDate,
    );
  }

  /// Returns whether there are any unread notifications
  bool get hasUnread => unreadNotifications > 0;

  /// Returns whether there are any urgent notifications
  bool get hasUrgent => urgentNotifications > 0;

  /// Returns the read percentage
  double get readPercentage =>
      totalNotifications > 0
          ? ((totalNotifications - unreadNotifications) / totalNotifications) *
              100
          : 0;
}
