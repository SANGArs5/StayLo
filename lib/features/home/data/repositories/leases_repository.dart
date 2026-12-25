import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../models/lease_model.dart';
import '../models/renter_lookup_model.dart';

class LeasesRepository {
  final ApiClient _apiClient;

  static LeasesRepository? _instance;
  factory LeasesRepository({ApiClient? apiClient}) {
    _instance ??= LeasesRepository._(apiClient: apiClient ?? ApiClient());
    return _instance!;
  }

  LeasesRepository._({required ApiClient apiClient}) : _apiClient = apiClient;

  /// Fetches landlord leases, optionally filtered by status ('ALL', 'ACTIVE', 'TERMINATED')
  Future<List<LeaseModel>> getLandlordLeases({String? status}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty && status.toUpperCase() != 'ALL') {
        queryParams['status'] = status.toUpperCase();
      }

      final response = await _apiClient.get(
        ApiConstants.leases,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final list = (response as List<dynamic>? ?? []);
      return list
          .whereType<Map<String, dynamic>>()
          .map((l) => LeaseModel.fromJson(l))
          .toList();
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch leases: $e');
    }
  }

  /// Fetches active lease for authenticated renter
  Future<LeaseModel?> getMyActiveLease() async {
    try {
      final response = await _apiClient.get(ApiConstants.renterActiveLease);
      final rawLease = response is Map<String, dynamic> ? response['lease'] : null;
      if (rawLease == null || rawLease is! Map<String, dynamic>) return null;
      return LeaseModel.fromJson(rawLease);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch active lease: $e');
    }
  }

  /// Searches active registered renter accounts for lease creation
  Future<List<RenterLookupModel>> lookupRenters([String? query]) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.rentersLookup,
        queryParameters: query != null && query.isNotEmpty ? {'query': query} : null,
      );
      final list = (response as List<dynamic>? ?? []);
      return list
          .whereType<Map<String, dynamic>>()
          .map((r) => RenterLookupModel.fromJson(r))
          .toList();
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to lookup renters: $e');
    }
  }

  /// Creates a new lease agreement in atomic transaction (marks room OCCUPIED)
  Future<LeaseModel> createLease({
    required String roomId,
    required String renterId,
    required DateTime startDate,
    DateTime? endDate,
    double? monthlyRent,
    int paymentDueDay = 5,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.leases,
        data: {
          'room_id': roomId,
          'renter_id': renterId,
          'start_date': startDate.toIso8601String(),
          if (endDate != null) 'end_date': endDate.toIso8601String(),
          if (monthlyRent != null) 'monthly_rent': monthlyRent,
          'payment_due_day': paymentDueDay,
        },
      );
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return LeaseModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to create lease: $e');
    }
  }

  /// Terminates an active lease in atomic transaction (marks room AVAILABLE)
  Future<void> terminateLease(String id) async {
    try {
      await _apiClient.patch(ApiConstants.terminateLease(id));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to terminate lease: $e');
    }
  }
}
