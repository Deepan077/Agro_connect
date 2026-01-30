import 'package:agro_connect/core/enums/user_role.dart';

class User {
  final String id;
  final String name;
  final String phoneNumber;
  final String? email;
  final UserRole role;
  final String? profileImage;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.role,
    this.profileImage,
    required this.createdAt,
    required this.updatedAt,
  });

  User copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? email,
    UserRole? role,
    String? profileImage,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      role: role ?? this.role,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone_number': phoneNumber, // Database expects phone_number
      'email': email,
      'role': role.label, // Use label instead of name to match database values
      'profile_image': profileImage, // Database expects profile_image
      'created_at': createdAt.toIso8601String(), // Database expects created_at
      'updated_at': updatedAt.toIso8601String(), // Database expects updated_at
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      phoneNumber:
          json['phone_number'] ?? json['phoneNumber'], // Handle both formats
      email: json['email'],
      role: UserRole.values.firstWhere(
        (role) => role.label == json['role'],
        orElse: () => UserRole.farmer,
      ),
      profileImage:
          json['profile_image'] ?? json['profileImage'], // Handle both formats
      createdAt: DateTime.parse(json['created_at'] ?? json['createdAt']),
      updatedAt: DateTime.parse(json['updated_at'] ?? json['updatedAt']),
    );
  }
}
