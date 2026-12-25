class MaintenanceSummary {
  final int openCount;
  final int inProgressCount;
  final int resolvedCount;
  final int totalCount;

  const MaintenanceSummary({
    this.openCount = 0,
    this.inProgressCount = 0,
    this.resolvedCount = 0,
    this.totalCount = 0,
  });

  factory MaintenanceSummary.fromJson(Map<String, dynamic> json) {
    int parseI(dynamic val) {
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? 0;
      return 0;
    }

    return MaintenanceSummary(
      openCount: parseI(json['open_count'] ?? json['openCount']),
      inProgressCount: parseI(json['in_progress_count'] ?? json['inProgressCount']),
      resolvedCount: parseI(json['resolved_count'] ?? json['resolvedCount']),
      totalCount: parseI(json['total_count'] ?? json['totalCount']),
    );
  }
}

class MaintenanceTicketModel {
  final String id;
  final String ticketCode;
  final String roomId;
  final String room;
  final String? leaseId;
  final String? renterId;
  final String? renter;
  final String? renterPhone;
  final String? landlordId;
  final String? landlord;
  final String title;
  final String? description;
  final String urgency;
  final String? imageUrl;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MaintenanceTicketModel({
    required this.id,
    required this.ticketCode,
    required this.roomId,
    required this.room,
    this.leaseId,
    this.renterId,
    this.renter,
    this.renterPhone,
    this.landlordId,
    this.landlord,
    required this.title,
    this.description,
    this.urgency = 'MEDIUM',
    this.imageUrl,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  /// Display priority matching the UI design ('LOW', 'MEDIUM', 'HIGH')
  String get priority => urgency.toUpperCase();

  /// Capitalized urgency ('Low', 'Medium', 'High')
  String get formattedUrgency {
    final lower = urgency.toLowerCase();
    if (lower.isEmpty) return 'Medium';
    return lower[0].toUpperCase() + lower.substring(1);
  }

  /// Display status ('OPEN', 'IN PROGRESS', 'RESOLVED')
  String get displayStatus => status.replaceAll('_', ' ').toUpperCase();

  String get formattedDate {
    if (createdAt == null) return 'Today';
    final now = DateTime.now();
    final diff = now.difference(createdAt!);
    if (diff.inDays == 0) return 'Today, ${_twoDigits(createdAt!.hour)}:${_twoDigits(createdAt!.minute)}';
    if (diff.inDays == 1) return 'Yesterday, ${_twoDigits(createdAt!.hour)}:${_twoDigits(createdAt!.minute)}';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[createdAt!.month - 1]} ${createdAt!.day}, ${createdAt!.year}';
  }

  String get shortDate {
    if (createdAt == null) return 'Today';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[createdAt!.month - 1]} ${createdAt!.day}';
  }

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  factory MaintenanceTicketModel.fromJson(Map<String, dynamic> json) {
    final rawRoom = json['room'];
    final Map<String, dynamic>? roomObj =
        rawRoom is Map<String, dynamic> ? rawRoom : null;
    final String? roomString = rawRoom is String ? rawRoom : null;

    final rawRenter = json['renter'];
    final Map<String, dynamic>? renterObj =
        rawRenter is Map<String, dynamic> ? rawRenter : null;
    final String? renterString = rawRenter is String ? rawRenter : null;

    final rawLandlord = json['landlord'];
    final Map<String, dynamic>? landlordObj =
        rawLandlord is Map<String, dynamic> ? rawLandlord : null;
    final String? landlordString = rawLandlord is String ? rawLandlord : null;

    final roomNumber = roomObj?['room_number']?.toString() ??
        roomObj?['roomNumber']?.toString() ??
        roomString ??
        json['room_number']?.toString() ??
        json['roomNumber']?.toString() ??
        '';

    final renterName = renterObj?['full_name']?.toString() ??
        renterObj?['fullName']?.toString() ??
        renterObj?['username']?.toString() ??
        renterString ??
        json['renter_name']?.toString() ??
        json['renterName']?.toString() ??
        '';

    final landlordName = landlordObj?['full_name']?.toString() ??
        landlordObj?['fullName']?.toString() ??
        landlordString ??
        json['landlord_name']?.toString() ??
        json['landlordName']?.toString() ??
        '';

    return MaintenanceTicketModel(
      id: json['id']?.toString() ?? '',
      ticketCode: json['ticket_code']?.toString() ??
          json['ticketCode']?.toString() ??
          json['id']?.toString() ??
          '',
      roomId: json['room_id']?.toString() ??
          json['roomId']?.toString() ??
          roomObj?['id']?.toString() ??
          '',
      room: roomNumber,
      leaseId: json['lease_id']?.toString() ?? json['leaseId']?.toString(),
      renterId: json['renter_id']?.toString() ?? json['renterId']?.toString() ?? renterObj?['id']?.toString(),
      renter: renterName,
      renterPhone: renterObj?['phone_number']?.toString() ?? renterObj?['phoneNumber']?.toString(),
      landlordId: json['landlord_id']?.toString() ?? json['landlordId']?.toString() ?? landlordObj?['id']?.toString(),
      landlord: landlordName,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      urgency: (json['urgency']?.toString() ?? 'MEDIUM').toUpperCase(),
      imageUrl: json['image_url']?.toString() ?? json['imageUrl']?.toString(),
      status: (json['status']?.toString() ?? 'OPEN').toUpperCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null),
    );
  }

  /// Converts directly to Map compatible with existing Flutter UI screens
  Map<String, dynamic> toMap() {
    return {
      'rawId': id,
      'id': ticketCode,
      'room': room,
      'title': title,
      'status': displayStatus,
      'priority': priority,
      'urgency': formattedUrgency,
      'description': description ?? '',
      'date': formattedDate,
      'shortDate': shortDate,
      'image': imageUrl,
      'renter': renter,
    };
  }
}
