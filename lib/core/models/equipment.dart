import 'package:flutter/material.dart';

/// Equipment model for agricultural equipment rentals
class Equipment {
  final String id;
  final String ownerId;
  final String name;
  final String type;
  final String? model;
  final int? yearManufactured;
  final String? description;
  final double? ratePerDay;
  final double? ratePerHour;
  final String availabilityStatus;
  final Map<String, dynamic>? location;
  final List<String>? images;
  final Map<String, dynamic>? specifications;
  final String? fuelType;
  final double? conditionRating;
  final DateTime? maintenanceDue;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime updatedAt;

  Equipment({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    this.model,
    this.yearManufactured,
    this.description,
    this.ratePerDay,
    this.ratePerHour,
    this.availabilityStatus = 'available',
    this.location,
    this.images,
    this.specifications,
    this.fuelType,
    this.conditionRating,
    this.maintenanceDue,
    this.isVerified = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates an Equipment from a database map
  factory Equipment.fromMap(Map<String, dynamic> map) {
    return Equipment(
      id: map['id'] ?? '',
      ownerId: map['owner_id'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? '',
      model: map['model'],
      yearManufactured: map['year_manufactured'],
      description: map['description'],
      ratePerDay: (map['daily_rate'] as num?)?.toDouble(),
      ratePerHour: (map['hourly_rate'] as num?)?.toDouble(),
      availabilityStatus: map['availability_status'] ?? 'available',
      location: map['location'] as Map<String, dynamic>?,
      images: map['images'] != null ? List<String>.from(map['images']) : null,
      specifications: map['specifications'] as Map<String, dynamic>?,
      fuelType: map['fuel_type'],
      conditionRating: (map['condition_rating'] as num?)?.toDouble(),
      maintenanceDue:
          map['maintenance_due'] != null
              ? DateTime.parse(map['maintenance_due'])
              : null,
      isVerified: map['is_verified'] ?? false,
      createdAt:
          map['created_at'] != null
              ? DateTime.parse(map['created_at'])
              : DateTime.now(),
      updatedAt:
          map['updated_at'] != null
              ? DateTime.parse(map['updated_at'])
              : DateTime.now(),
    );
  }

  /// Converts the Equipment to a database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'type': type,
      'model': model,
      'year_manufactured': yearManufactured,
      'description': description,
      'daily_rate': ratePerDay,
      'hourly_rate': ratePerHour,
      'availability_status': availabilityStatus,
      'location': location,
      'images': images,
      'specifications': specifications,
      'fuel_type': fuelType,
      'condition_rating': conditionRating,
      'maintenance_due': maintenanceDue?.toIso8601String(),
      'is_verified': isVerified,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Check if equipment is available for booking
  bool get isAvailable => availabilityStatus == 'available';

  /// Get display location string
  String get displayLocation {
    if (location == null) return 'Location not specified';
    final address = location!['address'] ?? '';
    final city = location!['city'] ?? '';
    final state = location!['state'] ?? '';
    return [address, city, state].where((s) => s.isNotEmpty).join(', ');
  }
}

/// Equipment booking model
class EquipmentBooking {
  final String id;
  final String equipmentId;
  final String renterId;
  final String ownerId;
  final DateTime startDate;
  final DateTime endDate;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final double? totalHours;
  final double? totalDays;
  final double rateAgreed;
  final double totalAmount;
  final double? depositAmount;
  final String status;
  final Map<String, dynamic>? pickupLocation;
  final bool deliveryRequired;
  final double? deliveryCharge;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  EquipmentBooking({
    required this.id,
    required this.equipmentId,
    required this.renterId,
    required this.ownerId,
    required this.startDate,
    required this.endDate,
    this.startTime,
    this.endTime,
    this.totalHours,
    this.totalDays,
    required this.rateAgreed,
    required this.totalAmount,
    this.depositAmount,
    this.status = 'pending',
    this.pickupLocation,
    this.deliveryRequired = false,
    this.deliveryCharge,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates an EquipmentBooking from a database map
  factory EquipmentBooking.fromMap(Map<String, dynamic> map) {
    return EquipmentBooking(
      id: map['id'] ?? '',
      equipmentId: map['equipment_id'] ?? '',
      renterId: map['renter_id'] ?? '',
      ownerId: map['owner_id'] ?? '',
      startDate:
          map['start_date'] != null
              ? DateTime.parse(map['start_date'])
              : DateTime.now(),
      endDate:
          map['end_date'] != null
              ? DateTime.parse(map['end_date'])
              : DateTime.now(),
      startTime:
          map['start_time'] != null ? _parseTimeOfDay(map['start_time']) : null,
      endTime:
          map['end_time'] != null ? _parseTimeOfDay(map['end_time']) : null,
      totalHours: (map['total_hours'] as num?)?.toDouble(),
      totalDays: (map['total_days'] as num?)?.toDouble(),
      rateAgreed: (map['rate_agreed'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      depositAmount: (map['deposit_amount'] as num?)?.toDouble(),
      status: map['status'] ?? 'pending',
      pickupLocation: map['pickup_location'] as Map<String, dynamic>?,
      deliveryRequired: map['delivery_required'] ?? false,
      deliveryCharge: (map['delivery_charge'] as num?)?.toDouble(),
      notes: map['notes'],
      createdAt:
          map['created_at'] != null
              ? DateTime.parse(map['created_at'])
              : DateTime.now(),
      updatedAt:
          map['updated_at'] != null
              ? DateTime.parse(map['updated_at'])
              : DateTime.now(),
    );
  }

  /// Converts the EquipmentBooking to a database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'equipment_id': equipmentId,
      'renter_id': renterId,
      'owner_id': ownerId,
      'start_date': startDate.toIso8601String().split('T')[0], // Date only
      'end_date': endDate.toIso8601String().split('T')[0], // Date only
      'start_time':
          startTime != null
              ? '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}:00'
              : null,
      'end_time':
          endTime != null
              ? '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}:00'
              : null,
      'total_hours': totalHours,
      'total_days': totalDays,
      'rate_agreed': rateAgreed,
      'total_amount': totalAmount,
      'deposit_amount': depositAmount,
      'status': status,
      'pickup_location': pickupLocation,
      'delivery_required': deliveryRequired,
      'delivery_charge': deliveryCharge,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Parse TimeOfDay from database time string
  static TimeOfDay _parseTimeOfDay(String timeString) {
    final parts = timeString.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;
      return TimeOfDay(hour: hour, minute: minute);
    }
    return const TimeOfDay(hour: 0, minute: 0);
  }

  /// Check if booking is active
  bool get isActive => ['pending', 'confirmed', 'in_use'].contains(status);

  /// Check if booking is completed
  bool get isCompleted => status == 'completed';

  /// Check if booking is cancelled
  bool get isCancelled => status == 'cancelled';
}
