class RoomSummary {
  final int total;
  final int available;
  final int occupied;
  final int maintenance;

  const RoomSummary({
    required this.total,
    required this.available,
    required this.occupied,
    required this.maintenance,
  });

  factory RoomSummary.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic val) {
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? 0;
      return 0;
    }

    return RoomSummary(
      total: parseInt(json['total']),
      available: parseInt(json['available']),
      occupied: parseInt(json['occupied']),
      maintenance: parseInt(json['maintenance']),
    );
  }
}

class RoomModel {
  final String id;
  final String roomNumber;
  final String buildingName;
  final String? propertyAddress;
  final double monthlyRent;
  final String status;
  final String? imageUrl;
  final String renter;
  final String? renterId;
  final String? activeLeaseId;
  final DateTime? createdAt;

  const RoomModel({
    required this.id,
    required this.roomNumber,
    required this.buildingName,
    this.propertyAddress,
    required this.monthlyRent,
    required this.status,
    this.imageUrl,
    this.renter = 'No renter',
    this.renterId,
    this.activeLeaseId,
    this.createdAt,
  });

  String get price => monthlyRent.toStringAsFixed(0);

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    final rawRent = json['monthly_rent'] ?? json['monthlyRent'] ?? json['price'];
    final rent = rawRent is num
        ? rawRent.toDouble()
        : double.tryParse(rawRent?.toString() ?? '0') ?? 0.0;

    final roomNum = json['room_number']?.toString() ??
        json['roomNumber']?.toString() ??
        json['number']?.toString() ??
        '';

    final building = json['building_name']?.toString() ??
        json['buildingName']?.toString() ??
        json['building']?.toString() ??
        '';

    final address = json['property_address']?.toString() ??
        json['propertyAddress']?.toString();

    final image = json['image_url']?.toString() ??
        json['imageUrl']?.toString();

    final renterName = json['renter']?.toString() ??
        json['renter_name']?.toString() ??
        json['renterName']?.toString() ??
        'No renter';

    return RoomModel(
      id: json['id']?.toString() ?? '',
      roomNumber: roomNum,
      buildingName: building,
      propertyAddress: (address != null && address.trim().isNotEmpty) ? address.trim() : null,
      monthlyRent: rent,
      status: (json['status']?.toString() ?? 'AVAILABLE').toUpperCase(),
      imageUrl: (image != null && image.trim().isNotEmpty) ? image.trim() : null,
      renter: renterName.trim().isEmpty ? 'No renter' : renterName.trim(),
      renterId: json['renter_id']?.toString() ?? json['renterId']?.toString(),
      activeLeaseId: json['active_lease_id']?.toString() ?? json['activeLeaseId']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'].toString())
              : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'number': roomNumber,
      'room_number': roomNumber,
      'roomNumber': roomNumber,
      'building': buildingName,
      'building_name': buildingName,
      'buildingName': buildingName,
      'property_address': propertyAddress,
      'propertyAddress': propertyAddress,
      'price': price,
      'monthly_rent': monthlyRent,
      'monthlyRent': monthlyRent,
      'status': status,
      'renter': renter,
      'renterName': renter,
      'renter_id': renterId,
      'renterId': renterId,
      'imageUrl': imageUrl,
      'image_url': imageUrl,
      'active_lease_id': activeLeaseId,
      'activeLeaseId': activeLeaseId,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
