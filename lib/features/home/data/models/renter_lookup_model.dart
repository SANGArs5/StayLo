class RenterLookupModel {
  final String id;
  final String fullName;
  final String username;
  final String? phoneNumber;
  final String email;

  const RenterLookupModel({
    required this.id,
    required this.fullName,
    required this.username,
    this.phoneNumber,
    required this.email,
  });

  factory RenterLookupModel.fromJson(Map<String, dynamic> json) {
    return RenterLookupModel(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? json['fullName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? json['phoneNumber']?.toString(),
      email: json['email']?.toString() ?? '',
    );
  }
}
