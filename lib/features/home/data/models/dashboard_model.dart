import '../../../auth/data/models/user_model.dart';

/// Financial metrics for Landlord Dashboard
class LandlordFinancialMetrics {
  final double expectedMonthly;
  final double collected;
  final double outstanding;
  final int paidPercentage;

  LandlordFinancialMetrics({
    required this.expectedMonthly,
    required this.collected,
    required this.outstanding,
    required this.paidPercentage,
  });

  factory LandlordFinancialMetrics.fromJson(Map<String, dynamic> json) {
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

    return LandlordFinancialMetrics(
      expectedMonthly: parseD(json['expected_monthly'] ?? json['expectedMonthly']),
      collected: parseD(json['collected']),
      outstanding: parseD(json['outstanding']),
      paidPercentage: parseI(json['paid_percentage'] ?? json['paidPercentage']),
    );
  }
}

/// Room metrics for Landlord Dashboard
class LandlordRoomMetrics {
  final int total;
  final int available;
  final int occupied;
  final int maintenance;

  LandlordRoomMetrics({
    required this.total,
    required this.available,
    required this.occupied,
    required this.maintenance,
  });

  factory LandlordRoomMetrics.fromJson(Map<String, dynamic> json) {
    int parseI(dynamic val) {
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? 0;
      return 0;
    }

    return LandlordRoomMetrics(
      total: parseI(json['total']),
      available: parseI(json['available']),
      occupied: parseI(json['occupied']),
      maintenance: parseI(json['maintenance']),
    );
  }
}

/// Aggregated response for Landlord Dashboard
class LandlordDashboardModel {
  final UserModel profile;
  final LandlordFinancialMetrics financial;
  final LandlordRoomMetrics rooms;
  final int activeLeasesCount;
  final int awaitingInvoicesCount;
  final int totalInvoicesCount;
  final int openMaintenanceCount;
  final int pendingPaymentSlipsCount;

  LandlordDashboardModel({
    required this.profile,
    required this.financial,
    required this.rooms,
    required this.activeLeasesCount,
    required this.awaitingInvoicesCount,
    required this.totalInvoicesCount,
    required this.openMaintenanceCount,
    required this.pendingPaymentSlipsCount,
  });

  factory LandlordDashboardModel.fromJson(Map<String, dynamic> json) {
    int parseI(dynamic val) {
      if (val is num) return val.toInt();
      if (val != null) return int.tryParse(val.toString()) ?? 0;
      return 0;
    }

    final profileMap = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : <String, dynamic>{};
    final financialMap = json['financial'] is Map<String, dynamic>
        ? json['financial'] as Map<String, dynamic>
        : <String, dynamic>{};
    final roomsMap = json['rooms'] is Map<String, dynamic>
        ? json['rooms'] as Map<String, dynamic>
        : <String, dynamic>{};

    final leasesMap = json['leases'] is Map<String, dynamic>
        ? json['leases'] as Map<String, dynamic>
        : null;
    final invoicesMap = json['invoices'] is Map<String, dynamic>
        ? json['invoices'] as Map<String, dynamic>
        : null;
    final maintenanceMap = json['maintenance'] is Map<String, dynamic>
        ? json['maintenance'] as Map<String, dynamic>
        : null;
    final paymentSlipsMap = json['payment_slips'] is Map<String, dynamic>
        ? json['payment_slips'] as Map<String, dynamic>
        : (json['paymentSlips'] is Map<String, dynamic>
            ? json['paymentSlips'] as Map<String, dynamic>
            : null);

    return LandlordDashboardModel(
      profile: UserModel.fromJson(profileMap),
      financial: LandlordFinancialMetrics.fromJson(financialMap),
      rooms: LandlordRoomMetrics.fromJson(roomsMap),
      activeLeasesCount:
          parseI(leasesMap?['active_count'] ?? leasesMap?['activeCount']),
      awaitingInvoicesCount: parseI(invoicesMap?['awaiting_payment_count'] ??
          invoicesMap?['awaitingPaymentCount']),
      totalInvoicesCount: parseI(invoicesMap?['total_invoices_count'] ??
          invoicesMap?['totalInvoicesCount']),
      openMaintenanceCount: parseI(
          maintenanceMap?['open_count'] ?? maintenanceMap?['openCount']),
      pendingPaymentSlipsCount: parseI(
          paymentSlipsMap?['pending_review_count'] ??
              paymentSlipsMap?['pendingReviewCount']),
    );
  }
}

/// Active Lease summary for Renter Dashboard
class RenterDashboardLease {
  final String id;
  final String roomNumber;
  final String buildingName;
  final String propertyAddress;
  final double monthlyRent;
  final DateTime? startDate;
  final DateTime? endDate;
  final int paymentDueDay;
  final String landlordName;
  final String landlordPhone;

  RenterDashboardLease({
    required this.id,
    required this.roomNumber,
    required this.buildingName,
    required this.propertyAddress,
    required this.monthlyRent,
    this.startDate,
    this.endDate,
    required this.paymentDueDay,
    required this.landlordName,
    required this.landlordPhone,
  });

  factory RenterDashboardLease.fromJson(Map<String, dynamic> json) {
    double parseD(dynamic val) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString()) ?? 0.0;
      return 0.0;
    }

    return RenterDashboardLease(
      id: json['id']?.toString() ?? '',
      roomNumber: json['room_number']?.toString() ?? json['roomNumber']?.toString() ?? json['room']?.toString() ?? '',
      buildingName: json['building_name']?.toString() ?? json['buildingName']?.toString() ?? json['building']?.toString() ?? '',
      propertyAddress: json['property_address']?.toString() ?? json['propertyAddress']?.toString() ?? '',
      monthlyRent: parseD(json['monthly_rent'] ?? json['monthlyRent']),
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'].toString())
          : (json['startDate'] != null ? DateTime.tryParse(json['startDate'].toString()) : null),
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'].toString())
          : (json['endDate'] != null ? DateTime.tryParse(json['endDate'].toString()) : null),
      paymentDueDay: (json['payment_due_day'] as num?)?.toInt() ??
          (json['paymentDueDay'] as num?)?.toInt() ??
          int.tryParse(json['payment_due_day']?.toString() ?? '') ??
          5,
      landlordName: json['landlord_name']?.toString() ?? json['landlordName']?.toString() ?? json['landlord']?.toString() ?? '',
      landlordPhone: json['landlord_phone']?.toString() ?? json['landlordPhone']?.toString() ?? '',
    );
  }
}

/// Next Payment for Renter Dashboard
class RenterDashboardPayment {
  final String id;
  final String invoiceCode;
  final double amount;
  final DateTime? dueDate;
  final int? billingMonth;
  final int? billingYear;
  final String status;
  final String room;
  final String? abaAccountName;
  final String? abaAccountNumber;

  RenterDashboardPayment({
    required this.id,
    required this.invoiceCode,
    required this.amount,
    this.dueDate,
    this.billingMonth,
    this.billingYear,
    required this.status,
    required this.room,
    this.abaAccountName,
    this.abaAccountNumber,
  });

  factory RenterDashboardPayment.fromJson(Map<String, dynamic> json) {
    double parseD(dynamic val) {
      if (val is num) return val.toDouble();
      if (val != null) return double.tryParse(val.toString()) ?? 0.0;
      return 0.0;
    }

    return RenterDashboardPayment(
      id: json['id']?.toString() ?? '',
      invoiceCode: json['invoice_code']?.toString() ?? json['invoiceCode']?.toString() ?? '',
      amount: parseD(json['amount'] ?? json['total_amount'] ?? json['totalAmount']),
      dueDate: json['due_date'] != null
          ? DateTime.tryParse(json['due_date'].toString())
          : (json['dueDate'] != null ? DateTime.tryParse(json['dueDate'].toString()) : null),
      billingMonth: (json['billing_month'] as num?)?.toInt() ?? (json['billingMonth'] as num?)?.toInt(),
      billingYear: (json['billing_year'] as num?)?.toInt() ?? (json['billingYear'] as num?)?.toInt(),
      status: (json['status']?.toString() ?? 'PENDING').toUpperCase(),
      room: json['room']?.toString() ?? json['room_number']?.toString() ?? '',
      abaAccountName: json['aba_account_name']?.toString() ?? json['abaAccountName']?.toString(),
      abaAccountNumber: json['aba_account_number']?.toString() ?? json['abaAccountNumber']?.toString(),
    );
  }
}

/// Latest Maintenance Ticket for Renter Dashboard
class RenterDashboardMaintenance {
  final String id;
  final String ticketCode;
  final String title;
  final String status;
  final String urgency;
  final DateTime? createdAt;
  final String room;

  RenterDashboardMaintenance({
    required this.id,
    required this.ticketCode,
    required this.title,
    required this.status,
    required this.urgency,
    this.createdAt,
    required this.room,
  });

  factory RenterDashboardMaintenance.fromJson(Map<String, dynamic> json) {
    return RenterDashboardMaintenance(
      id: json['id']?.toString() ?? '',
      ticketCode: json['ticket_code']?.toString() ?? json['ticketCode']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Maintenance issue',
      status: (json['status']?.toString() ?? 'OPEN').toUpperCase(),
      urgency: (json['urgency']?.toString() ?? 'MEDIUM').toUpperCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
      room: json['room']?.toString() ?? json['room_number']?.toString() ?? '',
    );
  }
}

/// Aggregated response for Renter Dashboard
class RenterDashboardModel {
  final UserModel profile;
  final RenterDashboardLease? lease;
  final RenterDashboardPayment? nextPayment;
  final double outstandingBalance;
  final RenterDashboardMaintenance? latestMaintenance;

  RenterDashboardModel({
    required this.profile,
    this.lease,
    this.nextPayment,
    required this.outstandingBalance,
    this.latestMaintenance,
  });

  factory RenterDashboardModel.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : <String, dynamic>{};

    return RenterDashboardModel(
      profile: UserModel.fromJson(profileMap),
      lease: json['lease'] is Map<String, dynamic>
          ? RenterDashboardLease.fromJson(json['lease'] as Map<String, dynamic>)
          : null,
      nextPayment: json['next_payment'] is Map<String, dynamic>
          ? RenterDashboardPayment.fromJson(
              json['next_payment'] as Map<String, dynamic>)
          : (json['nextPayment'] is Map<String, dynamic>
              ? RenterDashboardPayment.fromJson(
                  json['nextPayment'] as Map<String, dynamic>)
              : null),
      outstandingBalance: json['outstanding_balance'] is num
          ? (json['outstanding_balance'] as num).toDouble()
          : (double.tryParse(json['outstanding_balance']?.toString() ??
                  json['outstandingBalance']?.toString() ??
                  '') ??
              0.0),
      latestMaintenance: json['latest_maintenance'] is Map<String, dynamic>
          ? RenterDashboardMaintenance.fromJson(
              json['latest_maintenance'] as Map<String, dynamic>)
          : (json['latestMaintenance'] is Map<String, dynamic>
              ? RenterDashboardMaintenance.fromJson(
                  json['latestMaintenance'] as Map<String, dynamic>)
              : null),
    );
  }
}
