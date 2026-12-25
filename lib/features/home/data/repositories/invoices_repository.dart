import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../models/invoice_model.dart';

class InvoicesRepository {
  final ApiClient _apiClient;

  static InvoicesRepository? _instance;
  factory InvoicesRepository({ApiClient? apiClient}) {
    _instance ??= InvoicesRepository._(apiClient: apiClient ?? ApiClient());
    return _instance!;
  }

  InvoicesRepository._({required ApiClient apiClient}) : _apiClient = apiClient;

  /// Fetches invoices for the authenticated user (Landlord or Renter)
  Future<({List<InvoiceModel> invoices, InvoiceSummary summary})> getInvoices({
    String? status,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty && status.toUpperCase() != 'ALL') {
        queryParams['status'] = status.toUpperCase();
      }

      final response = await _apiClient.get(
        ApiConstants.invoices,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final rawList = response is Map<String, dynamic>
          ? (response['invoices'] as List<dynamic>? ?? [])
          : (response is List ? response : []);
      final invoices = rawList
          .whereType<Map<String, dynamic>>()
          .map((inv) => InvoiceModel.fromJson(inv))
          .toList();

      final summaryJson = (response is Map<String, dynamic> && response['summary'] is Map<String, dynamic>)
          ? response['summary'] as Map<String, dynamic>
          : <String, dynamic>{};
      final summary = InvoiceSummary.fromJson(summaryJson);

      return (invoices: invoices, summary: summary);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch invoices: $e');
    }
  }

  /// Fetches single invoice details by ID
  Future<InvoiceModel> getInvoice(String id) async {
    try {
      final response = await _apiClient.get(ApiConstants.invoice(id));
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return InvoiceModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch invoice details: $e');
    }
  }

  /// Landlord: Issue a new invoice
  Future<InvoiceModel> createInvoice({
    required String leaseId,
    required int billingMonth,
    required int billingYear,
    required DateTime issueDate,
    required DateTime dueDate,
    required double roomRent,
    double waterFee = 0.0,
    double electricityFee = 0.0,
    double garbageFee = 0.0,
    double motorParkingFee = 0.0,
    double bikeParkingFee = 0.0,
    double carParkingFee = 0.0,
    double otherCharges = 0.0,
    String? abaAccountName,
    String? abaAccountNumber,
    String? khqrImageUrl,
    bool requirePaymentReceipt = true,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.invoices,
        data: {
          'lease_id': leaseId,
          'billing_month': billingMonth,
          'billing_year': billingYear,
          'issue_date': issueDate.toIso8601String(),
          'due_date': dueDate.toIso8601String(),
          'room_rent': roomRent,
          'water_fee': waterFee,
          'electricity_fee': electricityFee,
          'garbage_fee': garbageFee,
          'motor_parking_fee': motorParkingFee,
          'bike_parking_fee': bikeParkingFee,
          'car_parking_fee': carParkingFee,
          'other_charges': otherCharges,
          if (abaAccountName != null && abaAccountName.isNotEmpty)
            'aba_account_name': abaAccountName.trim(),
          if (abaAccountNumber != null && abaAccountNumber.isNotEmpty)
            'aba_account_number': abaAccountNumber.trim(),
          if (khqrImageUrl != null && khqrImageUrl.isNotEmpty)
            'khqr_image_url': khqrImageUrl.trim(),
          'require_payment_receipt': requirePaymentReceipt,
        },
      );
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return InvoiceModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to create invoice: $e');
    }
  }

  /// Renter: Upload payment receipt slip for an invoice
  Future<PaymentSlipModel> uploadPaymentSlip({
    required String invoiceId,
    required String receiptImageUrl,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.invoicePaymentSlips(invoiceId),
        data: {
          'receipt_image_url': receiptImageUrl.trim(),
        },
      );
      final slipData = (response is Map<String, dynamic> && response['paymentSlip'] is Map<String, dynamic>)
          ? response['paymentSlip'] as Map<String, dynamic>
          : (response is Map<String, dynamic> ? response : <String, dynamic>{});
      return PaymentSlipModel.fromJson(slipData);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to upload payment slip: $e');
    }
  }

  /// Landlord: Verify payment slip and update invoice status atomically
  Future<InvoiceModel> verifyPayment({
    required String invoiceId,
    required String status, // 'PAID' or 'REJECTED'
    String? rejectionReason,
  }) async {
    try {
      final response = await _apiClient.patch(
        ApiConstants.verifyInvoicePayment(invoiceId),
        data: {
          'status': status.toUpperCase(),
          if (rejectionReason != null && rejectionReason.isNotEmpty)
            'rejection_reason': rejectionReason.trim(),
        },
      );
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return InvoiceModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to verify payment: $e');
    }
  }

  /// Landlord: Get payment slips submitted for review
  Future<List<PaymentSlipModel>> getPaymentSlips({String? status}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty && status.toUpperCase() != 'ALL') {
        queryParams['status'] = status.toUpperCase();
      }

      final response = await _apiClient.get(
        ApiConstants.paymentSlips,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final list = (response as List<dynamic>? ?? []);
      return list
          .whereType<Map<String, dynamic>>()
          .map((s) => PaymentSlipModel.fromJson(s))
          .toList();
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch payment slips: $e');
    }
  }

  /// Summary of payments (Collected vs Outstanding)
  Future<InvoiceSummary> getPaymentsSummary() async {
    try {
      final response = await _apiClient.get(ApiConstants.paymentsSummary);
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return InvoiceSummary.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch payments summary: $e');
    }
  }
}
