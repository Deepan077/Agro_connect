import 'package:flutter/material.dart';

/// Status of a job application
enum ApplicationStatus {
  pending(
    'pending',
    'Pending',
    'Application submitted, awaiting review',
    Colors.orange,
  ),
  reviewing(
    'reviewing',
    'Under Review',
    'Application is being reviewed by farmer',
    Colors.blue,
  ),
  shortlisted(
    'shortlisted',
    'Shortlisted',
    'Selected for further consideration',
    Colors.green,
  ),
  interviewed('interviewed', 'Interviewed', 'Interview completed', Colors.teal),
  accepted('accepted', 'Accepted', 'Application accepted', Colors.green),
  rejected('rejected', 'Rejected', 'Application rejected', Colors.red),
  withdrawn(
    'withdrawn',
    'Withdrawn',
    'Application withdrawn by worker',
    Colors.grey,
  ),
  expired('expired', 'Expired', 'Application deadline passed', Colors.grey);

  const ApplicationStatus(
    this.value,
    this.displayText,
    this.description,
    this.color,
  );

  final String value;
  final String displayText;
  final String description;
  final Color color;

  /// Returns whether this status indicates the application is still active
  bool get isActive =>
      [pending, reviewing, shortlisted, interviewed].contains(this);

  /// Returns whether this status indicates a final decision
  bool get isFinal => [accepted, rejected, withdrawn, expired].contains(this);

  /// Returns whether this status is considered positive
  bool get isPositive => [shortlisted, interviewed, accepted].contains(this);

  /// Returns the appropriate icon for this status
  IconData get icon {
    switch (this) {
      case pending:
        return Icons.hourglass_empty;
      case reviewing:
        return Icons.visibility;
      case shortlisted:
        return Icons.star;
      case interviewed:
        return Icons.record_voice_over;
      case accepted:
        return Icons.check_circle;
      case rejected:
        return Icons.cancel;
      case withdrawn:
        return Icons.remove_circle;
      case expired:
        return Icons.schedule;
    }
  }

  static ApplicationStatus fromString(String value) {
    return ApplicationStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => ApplicationStatus.pending,
    );
  }
}

/// Type of application method used
enum ApplicationType {
  direct('direct', 'Direct Application', 'Applied directly through the app'),
  referral('referral', 'Referral', 'Applied through a referral'),
  invitation('invitation', 'Invitation', 'Invited by farmer to apply');

  const ApplicationType(this.value, this.displayText, this.description);

  final String value;
  final String displayText;
  final String description;

  static ApplicationType fromString(String value) {
    return ApplicationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => ApplicationType.direct,
    );
  }
}

/// Priority level for application processing
enum ApplicationPriority {
  low('low', 'Low Priority', Colors.grey),
  normal('normal', 'Normal Priority', Colors.blue),
  high('high', 'High Priority', Colors.orange),
  urgent('urgent', 'Urgent', Colors.red);

  const ApplicationPriority(this.value, this.displayText, this.color);

  final String value;
  final String displayText;
  final Color color;

  static ApplicationPriority fromString(String value) {
    return ApplicationPriority.values.firstWhere(
      (priority) => priority.value == value,
      orElse: () => ApplicationPriority.normal,
    );
  }
}

/// Represents a job application from a worker to a farmer's job post
class JobApplication {
  final String id;
  final String jobPostId;
  final String workerId;
  final String workerName;
  final String workerPhone;
  final String? workerEmail;
  final ApplicationStatus status;
  final ApplicationType type;
  final ApplicationPriority priority;

  // Application details
  final String coverLetter;
  final List<String> skills;
  final List<String> experience;
  final int yearsOfExperience;
  final String? availability;
  final double? expectedPayRate;
  final String? payFrequencyPreference;
  final bool canProvideReferences;
  final List<String> references;

  // Location and transport
  final String? currentLocation;
  final bool hasOwnTransport;
  final double? maxTravelDistance; // in kilometers
  final bool willingToStayOnSite;

  // Additional information
  final String? additionalNotes;
  final List<String> certifications;
  final String? portfolioUrl;
  final List<String> attachments; // URLs to uploaded documents

  // Application metadata
  final DateTime appliedAt;
  final DateTime? reviewedAt;
  final DateTime? interviewDate;
  final DateTime? responseDate;
  final String? farmerNotes;
  final String? rejectionReason;
  final double? rating; // 1-5 rating from farmer

  // System fields
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  JobApplication({
    required this.id,
    required this.jobPostId,
    required this.workerId,
    required this.workerName,
    required this.workerPhone,
    this.workerEmail,
    this.status = ApplicationStatus.pending,
    this.type = ApplicationType.direct,
    this.priority = ApplicationPriority.normal,
    required this.coverLetter,
    this.skills = const [],
    this.experience = const [],
    this.yearsOfExperience = 0,
    this.availability,
    this.expectedPayRate,
    this.payFrequencyPreference,
    this.canProvideReferences = false,
    this.references = const [],
    this.currentLocation,
    this.hasOwnTransport = false,
    this.maxTravelDistance,
    this.willingToStayOnSite = false,
    this.additionalNotes,
    this.certifications = const [],
    this.portfolioUrl,
    this.attachments = const [],
    required this.appliedAt,
    this.reviewedAt,
    this.interviewDate,
    this.responseDate,
    this.farmerNotes,
    this.rejectionReason,
    this.rating,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  /// Creates a JobApplication from a database map
  factory JobApplication.fromMap(Map<String, dynamic> map) {
    return JobApplication(
      id: map['id'] ?? '',
      // Database uses 'job_id' not 'job_post_id'
      jobPostId: map['job_id'] ?? map['job_post_id'] ?? '',
      workerId: map['worker_id'] ?? '',
      workerName: map['worker_name'] ?? '',
      workerPhone: map['worker_phone'] ?? '',
      workerEmail: map['worker_email'],
      status: ApplicationStatus.fromString(map['status'] ?? 'pending'),
      // Database doesn't have type/priority fields, use defaults
      type: ApplicationType.direct,
      priority: ApplicationPriority.normal,
      coverLetter: map['cover_letter'] ?? '',
      skills:
          map['skills'] != null ? List<String>.from(map['skills']) : <String>[],
      // Database stores experience as single text field, convert to list
      experience:
          map['experience'] != null
              ? [map['experience'] as String]
              : <String>[],
      yearsOfExperience: 0, // Database doesn't have this field
      availability: map['availability'],
      // Database uses 'expected_wage' not 'expected_pay_rate'
      expectedPayRate:
          (map['expected_wage'] ?? map['expected_pay_rate'])?.toDouble(),
      payFrequencyPreference: null, // Database doesn't have this field
      canProvideReferences: false, // Database doesn't have this field
      // Database uses 'worker_references' not 'references'
      references:
          (map['worker_references'] ?? map['references']) != null
              ? List<String>.from(map['worker_references'] ?? map['references'])
              : <String>[],
      currentLocation: null, // Database doesn't have this field
      hasOwnTransport: false, // Database doesn't have this field
      maxTravelDistance: null, // Database doesn't have this field
      willingToStayOnSite: false, // Database doesn't have this field
      additionalNotes: null, // Database doesn't have this field
      certifications: <String>[], // Database doesn't have this field
      portfolioUrl: null, // Database doesn't have this field
      attachments: <String>[], // Database doesn't have this field
      appliedAt:
          map['applied_at'] != null
              ? DateTime.parse(map['applied_at'])
              : DateTime.now(),
      reviewedAt: null, // Database doesn't have this field
      interviewDate: null, // Database doesn't have this field
      responseDate: null, // Database doesn't have this field
      farmerNotes: null, // Database doesn't have this field
      rejectionReason: null, // Database doesn't have this field
      rating: null, // Database doesn't have this field
      createdAt:
          map['created_at'] != null
              ? DateTime.parse(map['created_at'])
              : DateTime.now(),
      updatedAt:
          map['updated_at'] != null
              ? DateTime.parse(map['updated_at'])
              : DateTime.now(),
      isActive: true, // Database doesn't have this field, assume active
    );
  }

  /// Converts the JobApplication to a database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'job_post_id': jobPostId,
      'worker_id': workerId,
      'worker_name': workerName,
      'worker_phone': workerPhone,
      'worker_email': workerEmail,
      'status': status.value,
      'type': type.value,
      'priority': priority.value,
      'cover_letter': coverLetter,
      'skills': skills,
      'experience': experience,
      'years_of_experience': yearsOfExperience,
      'availability': availability,
      'expected_pay_rate': expectedPayRate,
      'pay_frequency_preference': payFrequencyPreference,
      'can_provide_references': canProvideReferences,
      'references': references,
      'current_location': currentLocation,
      'has_own_transport': hasOwnTransport,
      'max_travel_distance': maxTravelDistance,
      'willing_to_stay_on_site': willingToStayOnSite,
      'additional_notes': additionalNotes,
      'certifications': certifications,
      'portfolio_url': portfolioUrl,
      'attachments': attachments,
      'applied_at': appliedAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'interview_date': interviewDate?.toIso8601String(),
      'response_date': responseDate?.toIso8601String(),
      'farmer_notes': farmerNotes,
      'rejection_reason': rejectionReason,
      'rating': rating,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_active': isActive,
    };
  }

  /// Creates a copy of this JobApplication with updated fields
  JobApplication copyWith({
    String? id,
    String? jobPostId,
    String? workerId,
    String? workerName,
    String? workerPhone,
    String? workerEmail,
    ApplicationStatus? status,
    ApplicationType? type,
    ApplicationPriority? priority,
    String? coverLetter,
    List<String>? skills,
    List<String>? experience,
    int? yearsOfExperience,
    String? availability,
    double? expectedPayRate,
    String? payFrequencyPreference,
    bool? canProvideReferences,
    List<String>? references,
    String? currentLocation,
    bool? hasOwnTransport,
    double? maxTravelDistance,
    bool? willingToStayOnSite,
    String? additionalNotes,
    List<String>? certifications,
    String? portfolioUrl,
    List<String>? attachments,
    DateTime? appliedAt,
    DateTime? reviewedAt,
    DateTime? interviewDate,
    DateTime? responseDate,
    String? farmerNotes,
    String? rejectionReason,
    double? rating,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return JobApplication(
      id: id ?? this.id,
      jobPostId: jobPostId ?? this.jobPostId,
      workerId: workerId ?? this.workerId,
      workerName: workerName ?? this.workerName,
      workerPhone: workerPhone ?? this.workerPhone,
      workerEmail: workerEmail ?? this.workerEmail,
      status: status ?? this.status,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      coverLetter: coverLetter ?? this.coverLetter,
      skills: skills ?? this.skills,
      experience: experience ?? this.experience,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      availability: availability ?? this.availability,
      expectedPayRate: expectedPayRate ?? this.expectedPayRate,
      payFrequencyPreference:
          payFrequencyPreference ?? this.payFrequencyPreference,
      canProvideReferences: canProvideReferences ?? this.canProvideReferences,
      references: references ?? this.references,
      currentLocation: currentLocation ?? this.currentLocation,
      hasOwnTransport: hasOwnTransport ?? this.hasOwnTransport,
      maxTravelDistance: maxTravelDistance ?? this.maxTravelDistance,
      willingToStayOnSite: willingToStayOnSite ?? this.willingToStayOnSite,
      additionalNotes: additionalNotes ?? this.additionalNotes,
      certifications: certifications ?? this.certifications,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      attachments: attachments ?? this.attachments,
      appliedAt: appliedAt ?? this.appliedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      interviewDate: interviewDate ?? this.interviewDate,
      responseDate: responseDate ?? this.responseDate,
      farmerNotes: farmerNotes ?? this.farmerNotes,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      rating: rating ?? this.rating,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Returns a summary of the application for display purposes
  String get applicationSummary {
    final buffer = StringBuffer();
    buffer.write('$workerName applied for job on ${_formatDate(appliedAt)}');

    if (yearsOfExperience > 0) {
      buffer.write(
        ' • $yearsOfExperience year${yearsOfExperience == 1 ? '' : 's'} experience',
      );
    }

    if (expectedPayRate != null) {
      buffer.write(' • Expected: ₹$expectedPayRate');
    }

    if (currentLocation != null) {
      buffer.write(' • Location: $currentLocation');
    }

    return buffer.toString();
  }

  /// Returns a formatted skills list for display
  String get skillsSummary {
    if (skills.isEmpty) return 'No specific skills mentioned';
    if (skills.length <= 3) return skills.join(', ');
    return '${skills.take(3).join(', ')} +${skills.length - 3} more';
  }

  /// Returns experience summary
  String get experienceSummary {
    if (experience.isEmpty) return 'No experience details provided';
    if (experience.length == 1) return experience.first;
    return '${experience.length} experience entries';
  }

  /// Returns time since application was submitted
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(appliedAt);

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

  /// Validates the application data
  List<String> validate() {
    final errors = <String>[];

    if (coverLetter.trim().isEmpty) {
      errors.add('Cover letter is required');
    }

    if (coverLetter.trim().length < 50) {
      errors.add('Cover letter should be at least 50 characters');
    }

    if (expectedPayRate != null && expectedPayRate! <= 0) {
      errors.add('Expected pay rate must be positive');
    }

    if (maxTravelDistance != null && maxTravelDistance! < 0) {
      errors.add('Travel distance cannot be negative');
    }

    if (rating != null && (rating! < 1 || rating! > 5)) {
      errors.add('Rating must be between 1 and 5');
    }

    return errors;
  }

  /// Helper method to format dates
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  String toString() {
    return 'JobApplication{id: $id, workerName: $workerName, status: ${status.displayText}, appliedAt: $appliedAt}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is JobApplication && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Summary statistics for job applications
class ApplicationStats {
  final int totalApplications;
  final int pendingApplications;
  final int reviewingApplications;
  final int shortlistedApplications;
  final int acceptedApplications;
  final int rejectedApplications;
  final double averageRating;
  final DateTime? lastApplicationDate;

  ApplicationStats({
    this.totalApplications = 0,
    this.pendingApplications = 0,
    this.reviewingApplications = 0,
    this.shortlistedApplications = 0,
    this.acceptedApplications = 0,
    this.rejectedApplications = 0,
    this.averageRating = 0.0,
    this.lastApplicationDate,
  });

  /// Creates stats from a list of applications
  factory ApplicationStats.fromApplications(List<JobApplication> applications) {
    if (applications.isEmpty) {
      return ApplicationStats();
    }

    final pending =
        applications
            .where((app) => app.status == ApplicationStatus.pending)
            .length;
    final reviewing =
        applications
            .where((app) => app.status == ApplicationStatus.reviewing)
            .length;
    final shortlisted =
        applications
            .where((app) => app.status == ApplicationStatus.shortlisted)
            .length;
    final accepted =
        applications
            .where((app) => app.status == ApplicationStatus.accepted)
            .length;
    final rejected =
        applications
            .where((app) => app.status == ApplicationStatus.rejected)
            .length;

    final ratingsSum = applications
        .where((app) => app.rating != null)
        .fold(0.0, (sum, app) => sum + app.rating!);
    final ratingsCount = applications.where((app) => app.rating != null).length;
    final averageRating = ratingsCount > 0 ? ratingsSum / ratingsCount : 0.0;

    final lastApplicationDate = applications
        .map((app) => app.appliedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return ApplicationStats(
      totalApplications: applications.length,
      pendingApplications: pending,
      reviewingApplications: reviewing,
      shortlistedApplications: shortlisted,
      acceptedApplications: accepted,
      rejectedApplications: rejected,
      averageRating: averageRating,
      lastApplicationDate: lastApplicationDate,
    );
  }

  /// Returns the active applications count
  int get activeApplications =>
      pendingApplications + reviewingApplications + shortlistedApplications;

  /// Returns the completed applications count
  int get completedApplications => acceptedApplications + rejectedApplications;

  /// Returns the response rate percentage
  double get responseRate =>
      totalApplications > 0
          ? (completedApplications / totalApplications) * 100
          : 0;

  /// Returns the acceptance rate percentage
  double get acceptanceRate =>
      completedApplications > 0
          ? (acceptedApplications / completedApplications) * 100
          : 0;
}
