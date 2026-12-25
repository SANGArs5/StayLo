import 'dart:convert';

/// StayLo Authenticated User Model
class UserModel {
  final String id;
  final String email;
  final String username;
  final String fullName;
  final String? phoneNumber;
  final String role;
  final bool isActive;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.username,
    required this.fullName,
    this.phoneNumber,
    required this.role,
    this.isActive = true,
    this.createdAt,
  });

  bool get isLandlord => role.toUpperCase() == 'LANDLORD';
  bool get isRenter => role.toUpperCase() == 'RENTER';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String? ?? '',
      fullName: json['fullName'] as String? ?? json['full_name'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? json['phone_number'] as String?,
      role: (json['role'] as String? ?? 'RENTER').toUpperCase(),
      isActive: json['isActive'] as bool? ?? json['is_active'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'role': role,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserModel.fromJsonString(String jsonString) {
    return UserModel.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }
}
