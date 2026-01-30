import 'package:flutter/material.dart';

/// Job categories for different types of agricultural work
enum JobCategory {
  harvesting('harvesting', 'Harvesting'),
  planting('planting', 'Planting'),
  irrigation('irrigation', 'Irrigation'),
  pestControl('pest_control', 'Pest Control'),
  equipmentOperation('equipment_operation', 'Equipment Operation'),
  generalLabor('general_labor', 'General Labor'),
  cropManagement('crop_management', 'Crop Management'),
  animalCare('animal_care', 'Animal Care'),
  maintenance('maintenance', 'Maintenance'),
  other('other', 'Other');

  const JobCategory(this.value, this.displayText);
  final String value;
  final String displayText;

  /// Get icon for UI display
  IconData get icon {
    switch (this) {
      case JobCategory.harvesting:
        return Icons.agriculture;
      case JobCategory.planting:
        return Icons.eco;
      case JobCategory.irrigation:
        return Icons.water_drop;
      case JobCategory.pestControl:
        return Icons.bug_report;
      case JobCategory.equipmentOperation:
        return Icons.precision_manufacturing;
      case JobCategory.generalLabor:
        return Icons.handyman;
      case JobCategory.cropManagement:
        return Icons.grass;
      case JobCategory.animalCare:
        return Icons.pets;
      case JobCategory.maintenance:
        return Icons.build;
      case JobCategory.other:
        return Icons.work;
    }
  }

  /// Get color for UI display
  Color get color {
    switch (this) {
      case JobCategory.harvesting:
        return Colors.orange;
      case JobCategory.planting:
        return Colors.green;
      case JobCategory.irrigation:
        return Colors.blue;
      case JobCategory.pestControl:
        return Colors.red;
      case JobCategory.equipmentOperation:
        return Colors.purple;
      case JobCategory.generalLabor:
        return Colors.brown;
      case JobCategory.cropManagement:
        return Colors.lightGreen;
      case JobCategory.animalCare:
        return Colors.pink;
      case JobCategory.maintenance:
        return Colors.grey;
      case JobCategory.other:
        return Colors.indigo;
    }
  }

  static JobCategory fromString(String value) {
    return JobCategory.values.firstWhere(
      (category) => category.value == value,
      orElse: () => JobCategory.other,
    );
  }
}

/// Urgency levels for job posts
enum JobUrgency {
  low('low', 'Low Priority'),
  medium('medium', 'Medium Priority'),
  high('high', 'High Priority'),
  urgent('urgent', 'Urgent');

  const JobUrgency(this.value, this.displayText);
  final String value;
  final String displayText;

  /// Get color for UI display
  Color get color {
    switch (this) {
      case JobUrgency.low:
        return Colors.green;
      case JobUrgency.medium:
        return Colors.orange;
      case JobUrgency.high:
        return Colors.red;
      case JobUrgency.urgent:
        return Colors.deepOrange;
    }
  }

  static JobUrgency fromString(String value) {
    return JobUrgency.values.firstWhere(
      (urgency) => urgency.value == value,
      orElse: () => JobUrgency.medium,
    );
  }
}

/// Pay frequency options
enum PayFrequency {
  hourly('hourly', 'Per Hour'),
  daily('daily', 'Per Day'),
  weekly('weekly', 'Per Week'),
  monthly('monthly', 'Per Month'),
  projectBased('project_based', 'Project Based');

  const PayFrequency(this.value, this.displayText);
  final String value;
  final String displayText;

  static PayFrequency fromString(String value) {
    return PayFrequency.values.firstWhere(
      (frequency) => frequency.value == value,
      orElse: () => PayFrequency.hourly,
    );
  }
}

/// Job post status
enum JobPostStatus {
  active('active', 'Active'),
  paused('paused', 'Paused'),
  filled('filled', 'Position Filled'),
  expired('expired', 'Expired'),
  cancelled('cancelled', 'Cancelled');

  const JobPostStatus(this.value, this.displayText);
  final String value;
  final String displayText;

  /// Get color for UI display
  Color get color {
    switch (this) {
      case JobPostStatus.active:
        return Colors.green;
      case JobPostStatus.paused:
        return Colors.orange;
      case JobPostStatus.filled:
        return Colors.blue;
      case JobPostStatus.expired:
        return Colors.grey;
      case JobPostStatus.cancelled:
        return Colors.red;
    }
  }

  static JobPostStatus fromString(String value) {
    return JobPostStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => JobPostStatus.active,
    );
  }
}

/// Represents a job posting by farmers
class JobPost {
  final String id;
  final String farmerId;
  final String title;
  final String description;
  final JobCategory category;
  final List<String> requirements;
  final String location;
  final double payRate;
  final PayFrequency payFrequency;
  final int estimatedHours;
  final int estimatedDays;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime applicationDeadline;
  final JobUrgency urgency;
  final JobPostStatus status;
  final int maxWorkers;
  final List<String> skills;
  final String? contactInfo;
  final bool providesTransport;
  final bool providesFood;
  final bool providesAccommodation;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int applicationCount;
  final String? farmerName;
  final String? farmerPhone;

  JobPost({
    required this.id,
    required this.farmerId,
    required this.title,
    required this.description,
    required this.category,
    required this.requirements,
    required this.location,
    required this.payRate,
    required this.payFrequency,
    required this.estimatedHours,
    required this.estimatedDays,
    required this.startDate,
    this.endDate,
    required this.applicationDeadline,
    required this.urgency,
    this.status = JobPostStatus.active,
    this.maxWorkers = 1,
    required this.skills,
    this.contactInfo,
    this.providesTransport = false,
    this.providesFood = false,
    this.providesAccommodation = false,
    required this.createdAt,
    this.updatedAt,
    this.applicationCount = 0,
    this.farmerName,
    this.farmerPhone,
  });

  factory JobPost.fromMap(Map<String, dynamic> map) {
    return JobPost(
      id: map['id'] ?? '',
      farmerId: map['farmer_id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: JobCategory.fromString(map['category'] ?? 'other'),
      requirements: List<String>.from(map['requirements'] ?? []),
      location: map['location'] ?? '',
      payRate: (map['pay_rate'] ?? 0.0).toDouble(),
      payFrequency: PayFrequency.fromString(map['pay_frequency'] ?? 'hourly'),
      estimatedHours: map['estimated_hours'] ?? 0,
      estimatedDays: map['estimated_days'] ?? 0,
      startDate: DateTime.parse(
        map['start_date'] ?? DateTime.now().toIso8601String(),
      ),
      endDate: map['end_date'] != null ? DateTime.parse(map['end_date']) : null,
      applicationDeadline: DateTime.parse(
        map['application_deadline'] ??
            DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      ),
      urgency: JobUrgency.fromString(map['urgency'] ?? 'medium'),
      status: JobPostStatus.fromString(map['status'] ?? 'active'),
      maxWorkers: map['max_workers'] ?? 1,
      skills: List<String>.from(map['skills'] ?? []),
      contactInfo: map['contact_info'],
      providesTransport: map['provides_transport'] ?? false,
      providesFood: map['provides_food'] ?? false,
      providesAccommodation: map['provides_accommodation'] ?? false,
      createdAt: DateTime.parse(
        map['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt:
          map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
      applicationCount: map['application_count'] ?? 0,
      farmerName: map['farmer_name'],
      farmerPhone: map['farmer_phone'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'farmer_id': farmerId,
      'title': title,
      'description': description,
      'category': category.value,
      'requirements': requirements,
      'location': location,
      'pay_rate': payRate,
      'pay_frequency': payFrequency.value,
      'estimated_hours': estimatedHours,
      'estimated_days': estimatedDays,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'application_deadline': applicationDeadline.toIso8601String(),
      'urgency': urgency.value,
      'status': status.value,
      'max_workers': maxWorkers,
      'skills': skills,
      'contact_info': contactInfo,
      'provides_transport': providesTransport,
      'provides_food': providesFood,
      'provides_accommodation': providesAccommodation,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'application_count': applicationCount,
      'farmer_name': farmerName,
      'farmer_phone': farmerPhone,
    };
  }

  /// Check if application deadline has passed
  bool get isExpired => DateTime.now().isAfter(applicationDeadline);

  /// Check if job is currently accepting applications
  bool get isAcceptingApplications =>
      status == JobPostStatus.active && !isExpired;

  /// Get days remaining until application deadline
  int get daysUntilDeadline =>
      applicationDeadline.difference(DateTime.now()).inDays;

  /// Check if job is urgent (deadline within 2 days or marked as urgent/high priority)
  bool get isUrgent =>
      urgency == JobUrgency.urgent ||
      urgency == JobUrgency.high ||
      daysUntilDeadline <= 2;

  /// Get estimated total payment
  double get estimatedTotalPay {
    switch (payFrequency) {
      case PayFrequency.hourly:
        return payRate * estimatedHours;
      case PayFrequency.daily:
        return payRate * estimatedDays;
      case PayFrequency.weekly:
        return payRate * (estimatedDays / 7).ceil();
      case PayFrequency.monthly:
        return payRate * (estimatedDays / 30).ceil();
      case PayFrequency.projectBased:
        return payRate;
    }
  }

  /// Create a copy with updated fields
  JobPost copyWith({
    String? id,
    String? farmerId,
    String? title,
    String? description,
    JobCategory? category,
    List<String>? requirements,
    String? location,
    double? payRate,
    PayFrequency? payFrequency,
    int? estimatedHours,
    int? estimatedDays,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? applicationDeadline,
    JobUrgency? urgency,
    JobPostStatus? status,
    int? maxWorkers,
    List<String>? skills,
    String? contactInfo,
    bool? providesTransport,
    bool? providesFood,
    bool? providesAccommodation,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? applicationCount,
    String? farmerName,
    String? farmerPhone,
  }) {
    return JobPost(
      id: id ?? this.id,
      farmerId: farmerId ?? this.farmerId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      requirements: requirements ?? this.requirements,
      location: location ?? this.location,
      payRate: payRate ?? this.payRate,
      payFrequency: payFrequency ?? this.payFrequency,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      estimatedDays: estimatedDays ?? this.estimatedDays,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      applicationDeadline: applicationDeadline ?? this.applicationDeadline,
      urgency: urgency ?? this.urgency,
      status: status ?? this.status,
      maxWorkers: maxWorkers ?? this.maxWorkers,
      skills: skills ?? this.skills,
      contactInfo: contactInfo ?? this.contactInfo,
      providesTransport: providesTransport ?? this.providesTransport,
      providesFood: providesFood ?? this.providesFood,
      providesAccommodation:
          providesAccommodation ?? this.providesAccommodation,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      applicationCount: applicationCount ?? this.applicationCount,
      farmerName: farmerName ?? this.farmerName,
      farmerPhone: farmerPhone ?? this.farmerPhone,
    );
  }
}
