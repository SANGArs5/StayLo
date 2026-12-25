import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../models/maintenance_ticket_model.dart';

class MaintenanceRepository {
  final ApiClient _apiClient;

  static MaintenanceRepository? _instance;
  factory MaintenanceRepository({ApiClient? apiClient}) {
    _instance ??= MaintenanceRepository._(apiClient: apiClient ?? ApiClient());
    return _instance!;
  }

  MaintenanceRepository._({required ApiClient apiClient})
      : _apiClient = apiClient;

  /// Fetches maintenance tickets for the authenticated user (Landlord or Renter)
  Future<({List<MaintenanceTicketModel> tickets, MaintenanceSummary summary})>
      getTickets({String? status}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (status != null && status.isNotEmpty && status.toUpperCase() != 'ALL') {
        queryParams['status'] = status.toUpperCase().replaceAll(' ', '_');
      }

      final response = await _apiClient.get(
        ApiConstants.maintenance,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final rawList = response is Map<String, dynamic>
          ? (response['tickets'] as List<dynamic>? ?? [])
          : (response is List ? response : []);
      final tickets = rawList
          .whereType<Map<String, dynamic>>()
          .map((t) => MaintenanceTicketModel.fromJson(t))
          .toList();

      final summaryJson = (response is Map<String, dynamic> && response['summary'] is Map<String, dynamic>)
          ? response['summary'] as Map<String, dynamic>
          : <String, dynamic>{};
      final summary = MaintenanceSummary.fromJson(summaryJson);

      return (tickets: tickets, summary: summary);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch maintenance tickets: $e');
    }
  }

  /// Fetches single maintenance ticket details by ID
  Future<MaintenanceTicketModel> getTicket(String id) async {
    try {
      final response = await _apiClient.get(ApiConstants.maintenanceTicket(id));
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return MaintenanceTicketModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch ticket details: $e');
    }
  }

  /// Renter: Create / report a new maintenance issue
  Future<MaintenanceTicketModel> createTicket({
    required String title,
    String? description,
    String urgency = 'MEDIUM',
    String? imageUrl,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.maintenance,
        data: {
          'title': title.trim(),
          if (description != null && description.isNotEmpty)
            'description': description.trim(),
          'urgency': urgency.toUpperCase(),
          if (imageUrl != null && imageUrl.isNotEmpty)
            'image_url': imageUrl.trim(),
        },
      );
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return MaintenanceTicketModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to create maintenance ticket: $e');
    }
  }

  /// Landlord: Update ticket status ('OPEN' -> 'IN_PROGRESS' -> 'RESOLVED')
  Future<MaintenanceTicketModel> updateTicketStatus({
    required String ticketId,
    required String status,
  }) async {
    try {
      final normalizedStatus = status.toUpperCase().replaceAll(' ', '_');
      final response = await _apiClient.patch(
        ApiConstants.updateMaintenanceStatus(ticketId),
        data: {
          'status': normalizedStatus,
        },
      );
      final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
      return MaintenanceTicketModel.fromJson(data);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to update ticket status: $e');
    }
  }
}
