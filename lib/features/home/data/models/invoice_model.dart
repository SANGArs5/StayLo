class PaymentSlipModel {
  final String id;
  final String invoiceId;
  final String renterId;
  final String receiptImageUrl;
  final String status;
  final String? rejectionReason;
  final String? reviewedById;
  final DateTime? reviewedAt;
  final DateTime? createdAt;

  const PaymentSlipModel({
    required this.id,
    required this.invoiceId,
    required this.renterId,
    required this.receiptImageUrl,
    required this.status,
    this.rejectionReason,
    this.reviewedById,
    this.reviewedAt,
    this.createdAt,
  });

  factory PaymentSlipModel.fromJson(Map<String, dynamic> json) {
    return PaymentSlipModel(
      id: json['id']?.toString() ?? '',
      invoiceId: json['invoiceId']?.toString() ?? json['invoice_id']?.toString() ?? '',
      renterId: json['renterId']?.toString() ?? json['renter_id']?.toString() ?? '',
      receiptImageUrl: json['receiptImageUrl']?.toString() ?? json['receipt_image_url']?.toString() ?? '',
      status: (json['status']?.toString() ?? 'PENDING_REVIEW').toUpperCase(),
      rejectionReason: json['rejectionReason']?.toString() ?? json['rejection_reason']?.toString(),
      reviewedById: json['reviewedById']?.toString() ?? json['reviewed_by']?.toString(),
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : (json['reviewed_at'] != null ? DateTime.tryParse(json['reviewed_at'].toString()) : null),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : (json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'renter_id': renterId,
      'receipt_image_url': receiptImageUrl,
      'status': status,
      'rejection_reason': rejectionReason,
      'reviewed_by': reviewedById,
      'reviewed_at': reviewedAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

class InvoiceSummary {
  final double collectedTotal;
  final double outstandingTotal;
  final int pendingCount;
  final int paidCount;
  final int rejectedCount;
  final int totalCount;
  final int pendingSlipsCount;

  const InvoiceSummary({
    this.collectedTotal = 0.0,
    this.outstandingTotal = 0.0,
    this.pendingCount = 0,
    this.paidCount = 0,
    this.rejectedCount = 0,
    this.totalCount = 0,
    this.pendingSlipsCount = 0,
  });

  factory InvoiceSummary.fromJson(Map<String, dynamic> json) {
    double parseD(dynamic val) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString()) ?? 0.0;
      return 0.0;
    }
    int parseI(dynamic val) {
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? 0;
      return 0;
    }

    return InvoiceSummary(
      collectedTotal: parseD(json['collected_total'] ?? json['collectedTotal']),
      outstandingTotal: parseD(json['outstanding_total'] ?? json['outstandingTotal']),
      pendingCount: parseI(json['pending_count'] ?? json['pendingCount']),
      paidCount: parseI(json['paid_count'] ?? json['paidCount']),
      rejectedCount: parseI(json['rejected_count'] ?? json['rejectedCount']),
      totalCount: parseI(json['total_count'] ?? json['totalCount']),
      pendingSlipsCount: parseI(json['pending_slips_count'] ?? json['pendingSlipsCount']),
    );
  }
}

class InvoiceModel {
  final String id;
  final String invoiceCode;
  final String? leaseId;
  final String room;
  final String building;
  final String renter;
  final String? renterId;
  final String? renterPhone;
  final String landlord;
  final String? landlordId;
  final String landlordAccount;
  final int billingMonth;
  final int billingYear;
  final DateTime? issueDate;
  final DateTime? dueDate;
  final double roomRent;
  final double waterFee;
  final double electricityFee;
  final double garbageFee;
  final double motorParkingFee;
  final double bikeParkingFee;
  final double carParkingFee;
  final double otherCharges;
  final double totalAmount;
  final String abaAccountName;
  final String abaAccountNumber;
  final String? khqrImageUrl;
  final bool requirePaymentReceipt;
  final String status;
  final List<PaymentSlipModel> paymentSlips;
  final DateTime? createdAt;

  const InvoiceModel({
    required this.id,
    required this.invoiceCode,
    this.leaseId,
    required this.room,
    required this.building,
    required this.renter,
    this.renterId,
    this.renterPhone,
    required this.landlord,
    this.landlordId,
    required this.landlordAccount,
    this.billingMonth = 10,
    this.billingYear = 2025,
    this.issueDate,
    this.dueDate,
    this.roomRent = 0.0,
    this.waterFee = 0.0,
    this.electricityFee = 0.0,
    this.garbageFee = 0.0,
    this.motorParkingFee = 0.0,
    this.bikeParkingFee = 0.0,
    this.carParkingFee = 0.0,
    this.otherCharges = 0.0,
    required this.totalAmount,
    this.abaAccountName = 'Sang Tey',
    this.abaAccountNumber = '007 810 875',
    this.khqrImageUrl,
    this.requirePaymentReceipt = true,
    required this.status,
    this.paymentSlips = const [],
    this.createdAt,
  });

  static const List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  static const List<String> _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  String get monthName => (billingMonth >= 1 && billingMonth <= 12)
      ? _months[billingMonth - 1]
      : 'October';

  String get period => '$monthName $billingYear';

  String get amount => '\$${totalAmount.toStringAsFixed(2)}';

  String get formattedDue {
    if (dueDate == null) return 'Due $monthName 5, $billingYear';
    final m = _shortMonths[dueDate!.month - 1];
    return 'Due $m ${dueDate!.day}, ${dueDate!.year}';
  }

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final rawLease = json['lease'];
    final Map<String, dynamic>? lease =
        rawLease is Map<String, dynamic> ? rawLease : null;

    final rawRoom = (lease != null ? lease['room'] : null) ?? json['room'];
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
        '';

    final landlordName = landlordObj?['full_name']?.toString() ??
        landlordObj?['fullName']?.toString() ??
        landlordString ??
        json['landlord_name']?.toString() ??
        json['landlordName']?.toString() ??
        json['aba_account_name']?.toString() ??
        json['abaAccountName']?.toString() ??
        'Sang Tey';

    final landlordAcct = json['aba_account_number']?.toString() ??
        json['abaAccountNumber']?.toString() ??
        json['landlordAccount']?.toString() ??
        '';

    double parseNum(dynamic val) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString()) ?? 0.0;
      return 0.0;
    }

    final rawSlips = json['paymentSlips'] ?? json['payment_slips'];
    final slips = rawSlips is List
        ? rawSlips
            .whereType<Map<String, dynamic>>()
            .map((s) => PaymentSlipModel.fromJson(s))
            .toList()
        : <PaymentSlipModel>[];

    return InvoiceModel(
      id: json['id']?.toString() ?? '',
      invoiceCode: json['invoice_code']?.toString() ??
          json['invoiceCode']?.toString() ??
          json['id']?.toString() ??
          '',
      leaseId: json['lease_id']?.toString() ?? json['leaseId']?.toString(),
      room: roomName,
      building: buildingName,
      renter: renterName,
      renterId: json['renter_id']?.toString() ?? json['renterId']?.toString() ?? renterObj?['id']?.toString(),
      renterPhone: renterObj?['phone_number']?.toString() ?? renterObj?['phoneNumber']?.toString(),
      landlord: landlordName,
      landlordId: json['landlord_id']?.toString() ?? json['landlordId']?.toString() ?? landlordObj?['id']?.toString(),
      landlordAccount: landlordAcct,
      billingMonth: (json['billing_month'] as num?)?.toInt() ??
          (json['billingMonth'] as num?)?.toInt() ??
          int.tryParse(json['billing_month']?.toString() ?? '') ??
          DateTime.now().month,
      billingYear: (json['billing_year'] as num?)?.toInt() ??
          (json['billingYear'] as num?)?.toInt() ??
          int.tryParse(json['billing_year']?.toString() ?? '') ??
          DateTime.now().year,
      issueDate: json['issue_date'] != null
          ? DateTime.tryParse(json['issue_date'].toString())
          : (json['issueDate'] != null ? DateTime.tryParse(json['issueDate'].toString()) : null),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString())
          : (json['dueDate'] != null ? DateTime.tryParse(json['dueDate'].toString()) : null),
      roomRent: parseNum(json['room_rent'] ?? json['roomRent']),
      waterFee: parseNum(json['water_fee'] ?? json['waterFee']),
      electricityFee: parseNum(json['electricity_fee'] ?? json['electricityFee']),
      garbageFee: parseNum(json['garbage_fee'] ?? json['garbageFee']),
      motorParkingFee: parseNum(json['motor_parking_fee'] ?? json['motorParkingFee']),
      bikeParkingFee: parseNum(json['bike_parking_fee'] ?? json['bikeParkingFee']),
      carParkingFee: parseNum(json['car_parking_fee'] ?? json['carParkingFee']),
      otherCharges: parseNum(json['other_charges'] ?? json['otherCharges']),
      totalAmount: parseNum(json['total_amount'] ?? json['totalAmount']),
      abaAccountName: json['aba_account_name']?.toString() ?? json['abaAccountName']?.toString() ?? '',
      abaAccountNumber: landlordAcct,
      khqrImageUrl: json['khqr_image_url']?.toString() ?? json['khqrImageUrl']?.toString(),
      requirePaymentReceipt: json['require_payment_receipt'] as bool? ?? json['requirePaymentReceipt'] as bool? ?? true,
      status: (json['status']?.toString() ?? 'PENDING').toUpperCase(),
      paymentSlips: slips,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
    );
  }

  /// Converts model directly to a Map matching the existing Flutter UI screens format
  Map<String, dynamic> toMap() {
    return {
      'rawId': id,
      'id': invoiceCode,
      'renter': renter,
      'room': room,
      'building': building,
      'due': formattedDue,
      'amount': amount,
      'status': status,
      'period': period,
      'month': monthName,
      'rent': '\$${roomRent.toStringAsFixed(2)}',
      'water': '\$${waterFee.toStringAsFixed(2)}',
      'electricity': '\$${electricityFee.toStringAsFixed(2)}',
      'garbage': '\$${garbageFee.toStringAsFixed(2)}',
      'motorParking': '\$${motorParkingFee.toStringAsFixed(2)}',
      'bikeParking': '\$${bikeParkingFee.toStringAsFixed(2)}',
      'carParking': '\$${carParkingFee.toStringAsFixed(2)}',
      'otherCharges': '\$${otherCharges.toStringAsFixed(2)}',
      'landlordName': landlord,
      'landlordAccount': landlordAccount,
      'aba_account_name': abaAccountName,
      'abaAccountName': abaAccountName,
      'aba_account_number': abaAccountNumber,
      'abaAccountNumber': abaAccountNumber,
      'paymentSlips': paymentSlips.map((s) => s.toMap()).toList(),
    };
  }
}
