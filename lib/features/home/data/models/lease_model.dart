class LeaseModel {
  final String id;
  final String roomId;
  final String room;
  final String building;
  final String? propertyAddress;
  final String? roomImage;
  final String? renterId;
  final String renter;
  final String? renterPhone;
  final String? renterEmail;
  final String? landlordId;
  final String? landlord;
  final String? landlordPhone;
  final String? landlordEmail;
  final double monthlyRent;
  final int paymentDueDay;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status;
  final DateTime? createdAt;

  const LeaseModel({
    required this.id,
    required this.roomId,
    required this.room,
    required this.building,
    this.propertyAddress,
    this.roomImage,
    this.renterId,
    required this.renter,
    this.renterPhone,
    this.renterEmail,
    this.landlordId,
    this.landlord,
    this.landlordPhone,
    this.landlordEmail,
    required this.monthlyRent,
    this.paymentDueDay = 5,
    this.startDate,
    this.endDate,
    required this.status,
    this.createdAt,
  });

  String get price => monthlyRent.toStringAsFixed(0);

  String get formattedPeriod {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    if (startDate == null && endDate == null) return 'Ongoing';
    if (startDate != null && endDate == null) {
      final s = '${months[startDate!.month - 1]} ${startDate!.day}, ${startDate!.year}';
      return '$s – Ongoing';
    }
    if (startDate == null && endDate != null) {
      final e = '${months[endDate!.month - 1]} ${endDate!.day}, ${endDate!.year}';
      return 'Until $e';
    }
    final s = '${months[startDate!.month - 1]} ${startDate!.day}, ${startDate!.year}';
    final e = '${months[endDate!.month - 1]} ${endDate!.day}, ${endDate!.year}';
    return '$s – $e';
  }

  factory LeaseModel.fromJson(Map<String, dynamic> json) {
    final rawRent = json['monthly_rent_snapshot'] ??
        json['monthlyRentSnapshot'] ??
        json['monthly_rent'] ??
        json['monthlyRent'] ??
        json['price'];
    final rent = rawRent is num
        ? rawRent.toDouble()
        : double.tryParse(rawRent?.toString() ?? '0') ?? 0.0;

    final rawRoom = json['room'];
    final Map<String, dynamic>? roomObj =
        rawRoom is Map<String, dynamic> ? rawRoom : (json['room_details'] is Map<String, dynamic> ? json['room_details'] as Map<String, dynamic> : null);
    final String? roomString = rawRoom is String ? rawRoom : null;

    final rawRenter = json['renter'];
    final Map<String, dynamic>? renterObj =
        rawRenter is Map<String, dynamic> ? rawRenter : (json['renter_details'] is Map<String, dynamic> ? json['renter_details'] as Map<String, dynamic> : null);
    final String? renterString = rawRenter is String ? rawRenter : null;

    final rawLandlord = json['landlord'];
    final Map<String, dynamic>? landlordObj =
        rawLandlord is Map<String, dynamic> ? rawLandlord : (json['landlord_details'] is Map<String, dynamic> ? json['landlord_details'] as Map<String, dynamic> : null);
    final String? landlordString = rawLandlord is String ? rawLandlord : null;

    final roomName = roomObj?['room_number']?.toString() ??
        roomObj?['roomNumber']?.toString() ??
        roomString ??
        json['room_number']?.toString() ??
        json['roomNumber']?.toString() ??
        '';

    final buildingName = roomObj?['building_name']?.toString() ??
        roomObj?['buildingName']?.toString() ??
        json['building']?.toString() ??
        json['building_name']?.toString() ??
        json['buildingName']?.toString() ??
        '';

    final renterName = renterObj?['full_name']?.toString() ??
        renterObj?['fullName']?.toString() ??
        renterObj?['username']?.toString() ??
        renterString ??
        json['renter_name']?.toString() ??
        json['renterName']?.toString() ??
        'No renter';

    final landlordName = landlordObj?['full_name']?.toString() ??
        landlordObj?['fullName']?.toString() ??
        landlordString ??
        json['landlord_name']?.toString() ??
        json['landlordName']?.toString();

    final roomImg = roomObj?['image_url']?.toString() ??
        roomObj?['imageUrl']?.toString() ??
        json['room_image']?.toString() ??
        json['roomImage']?.toString() ??
        json['imageUrl']?.toString() ??
        json['image_url']?.toString();

    final propAddr = roomObj?['property_address']?.toString() ??
        roomObj?['propertyAddress']?.toString() ??
        json['property_address']?.toString() ??
        json['propertyAddress']?.toString();

    return LeaseModel(
      id: json['id']?.toString() ?? '',
      roomId: json['room_id']?.toString() ??
          json['roomId']?.toString() ??
          roomObj?['id']?.toString() ??
          '',
      room: roomName.isNotEmpty ? roomName : 'Room',
      building: buildingName,
      propertyAddress: propAddr,
      roomImage: roomImg,
      renterId: json['renter_id']?.toString() ?? json['renterId']?.toString() ?? renterObj?['id']?.toString(),
      renter: renterName,
      renterPhone: renterObj?['phone_number']?.toString() ?? renterObj?['phoneNumber']?.toString() ?? json['renter_phone']?.toString() ?? json['renterPhone']?.toString(),
      renterEmail: renterObj?['email']?.toString() ?? json['renter_email']?.toString() ?? json['renterEmail']?.toString(),
      landlordId: json['landlord_id']?.toString() ?? json['landlordId']?.toString() ?? landlordObj?['id']?.toString(),
      landlord: landlordName,
      landlordPhone: landlordObj?['phone_number']?.toString() ?? landlordObj?['phoneNumber']?.toString() ?? json['landlord_phone']?.toString() ?? json['landlordPhone']?.toString(),
      landlordEmail: landlordObj?['email']?.toString() ?? json['landlord_email']?.toString() ?? json['landlordEmail']?.toString(),
      monthlyRent: rent,
      paymentDueDay: (json['payment_due_day'] as num?)?.toInt() ??
          (json['paymentDueDay'] as num?)?.toInt() ??
          int.tryParse(json['payment_due_day']?.toString() ?? '') ??
          5,
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'].toString())
          : (json['startDate'] != null ? DateTime.tryParse(json['startDate'].toString()) : null),
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'].toString())
          : (json['endDate'] != null ? DateTime.tryParse(json['endDate'].toString()) : null),
      status: (json['status']?.toString() ?? 'ACTIVE').toUpperCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'roomId': roomId,
      'room': room,
      'room_number': room,
      'roomNumber': room,
      'building': building,
      'building_name': building,
      'buildingName': building,
      'property_address': propertyAddress,
      'propertyAddress': propertyAddress,
      'room_image': roomImage,
      'imageUrl': roomImage,
      'renter': renter,
      'renterName': renter,
      'renter_id': renterId,
      'renterId': renterId,
      'period': formattedPeriod,
      'price': price,
      'monthly_rent': monthlyRent,
      'monthlyRent': monthlyRent,
      'payment_due_day': paymentDueDay,
      'paymentDueDay': paymentDueDay,
      'start_date': startDate?.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'status': status,
    };
  }
}
