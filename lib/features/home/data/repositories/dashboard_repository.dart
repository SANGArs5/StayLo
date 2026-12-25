import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../models/dashboard_model.dart';

/// Centralized repository for Landlord and Renter dashboard summaries
class DashboardRepository {
  final ApiClient apiClient;

  DashboardRepository({ApiClient? apiClient})
      : apiClient = apiClient ?? ApiClient();

  /// Fetches real-time aggregated metrics for the Landlord dashboard
  Future<LandlordDashboardModel> getLandlordDashboard() async {
    final response = await apiClient.get(ApiConstants.landlordDashboard);
    final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
    return LandlordDashboardModel.fromJson(data);
  }

  /// Fetches active lease, next payment, and latest maintenance update for the Renter dashboard
  Future<RenterDashboardModel> getRenterDashboard() async {
    final response = await apiClient.get(ApiConstants.renterDashboard);
    final data = response is Map<String, dynamic> ? response : <String, dynamic>{};
    return RenterDashboardModel.fromJson(data);
  }
}
