import 'package:flutter/material.dart';

/// Status options for daily availability
enum AvailabilityStatus {
  available('available', '🟢 Available'),
  busy('busy', '🔴 Busy'),
  partial('partial', '🟡 Partial'),
  absent('absent', '⚫ Absent');

  const AvailabilityStatus(this.value, this.displayText);
  final String value;
  final String displayText;

  /// Get color for UI display
  Color get color {
    switch (this) {
      case AvailabilityStatus.available:
        return Colors.green;
      case AvailabilityStatus.busy:
        return Colors.red;
      case AvailabilityStatus.partial:
        return Colors.orange;
      case AvailabilityStatus.absent:
        return Colors.grey;
    }
  }

  /// Get icon for UI display
  IconData get icon {
    switch (this) {
      case AvailabilityStatus.available:
        return Icons.check_circle;
      case AvailabilityStatus.busy:
        return Icons.cancel;
      case AvailabilityStatus.partial:
        return Icons.schedule;
      case AvailabilityStatus.absent:
        return Icons.not_interested;
    }
  }

  static AvailabilityStatus fromString(String value) {
    return AvailabilityStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => AvailabilityStatus.absent,
    );
  }
}

/// Represents daily availability status for Workers, Shop Owners, and Equipment Holders
class DailyStatus {
  final String id;
  final String userId;
  final AvailabilityStatus status;
  final DateTime date;
  final String? availableFrom;
  final String? availableUntil;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;

  DailyStatus({
    required this.id,
    required this.userId,
    required this.status,
    required this.date,
    this.availableFrom,
    this.availableUntil,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  factory DailyStatus.fromMap(Map<String, dynamic> map) {
    return DailyStatus(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      status: AvailabilityStatus.fromString(map['status'] ?? 'absent'),
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
      availableFrom: map['available_from'],
      availableUntil: map['available_until'],
      notes: map['notes'],
      createdAt: DateTime.parse(
        map['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt:
          map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'status': status.value,
      'date': date.toIso8601String().split('T')[0], // YYYY-MM-DD format
      'available_from': availableFrom,
      'available_until': availableUntil,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  /// Check if the user is available at a specific time
  bool isAvailableAt(String time) {
    if (status != AvailabilityStatus.available &&
        status != AvailabilityStatus.partial) {
      return false;
    }

    if (availableFrom == null || availableUntil == null) {
      return status == AvailabilityStatus.available;
    }

    // Simple time comparison (assuming HH:MM format)
    return time.compareTo(availableFrom!) >= 0 &&
        time.compareTo(availableUntil!) <= 0;
  }

  /// Get status color for UI
  String get statusColor {
    switch (status) {
      case AvailabilityStatus.available:
        return '#4CAF50'; // Green
      case AvailabilityStatus.busy:
        return '#F44336'; // Red
      case AvailabilityStatus.partial:
        return '#FF9800'; // Orange
      case AvailabilityStatus.absent:
        return '#9E9E9E'; // Grey
    }
  }

  /// Create a copy with updated fields
  DailyStatus copyWith({
    String? id,
    String? userId,
    AvailabilityStatus? status,
    DateTime? date,
    String? availableFrom,
    String? availableUntil,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyStatus(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      date: date ?? this.date,
      availableFrom: availableFrom ?? this.availableFrom,
      availableUntil: availableUntil ?? this.availableUntil,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
