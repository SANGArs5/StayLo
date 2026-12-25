import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../models/room_model.dart';

class RoomsRepository {
  final ApiClient _apiClient;

  static RoomsRepository? _instance;
  factory RoomsRepository({ApiClient? apiClient}) {
    _instance ??= RoomsRepository._(apiClient: apiClient ?? ApiClient());
    return _instance!;
  }

  RoomsRepository._({required ApiClient apiClient}) : _apiClient = apiClient;

  /// Fetches all rooms owned by the authenticated landlord along with summary counts
  Future<({List<RoomModel> rooms, RoomSummary summary})> getRooms() async {
    try {
      final response = await _apiClient.get(ApiConstants.rooms);
      final List<dynamic> roomsRaw = response is List
          ? response
          : (response is Map<String, dynamic> ? (response['rooms'] as List<dynamic>? ?? []) : []);
      final rooms = roomsRaw
          .whereType<Map<String, dynamic>>()
          .map((r) => RoomModel.fromJson(r))
          .toList();
      final summaryJson = (response is Map<String, dynamic> ? response['summary'] as Map<String, dynamic>? : null) ?? {};
      final summary = RoomSummary.fromJson(summaryJson);
      return (rooms: rooms, summary: summary);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to fetch rooms: $e');
    }
  }

  /// Registers a new room in the database
  Future<RoomModel> createRoom({
    required String roomNumber,
    required String buildingName,
    required double monthlyRent,
    String status = 'AVAILABLE',
    String? propertyAddress,
    String? imageUrl,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.rooms,
        data: {
          'room_number': roomNumber.trim(),
          'building_name': buildingName.trim(),
          'monthly_rent': monthlyRent,
          'status': status.toUpperCase(),
          if (propertyAddress != null && propertyAddress.isNotEmpty)
            'property_address': propertyAddress.trim(),
          if (imageUrl != null && imageUrl.isNotEmpty)
            'image_url': imageUrl.trim(),
        },
      );
      final Map<String, dynamic> roomJson = response is Map<String, dynamic>
          ? (response['room'] is Map<String, dynamic> ? response['room'] as Map<String, dynamic> : response)
          : {};
      return RoomModel.fromJson(roomJson);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to create room: $e');
    }
  }

  /// Updates room pricing, building, or status
  Future<RoomModel> updateRoom(
    String id, {
    String? roomNumber,
    String? buildingName,
    double? monthlyRent,
    String? status,
    String? propertyAddress,
    String? imageUrl,
  }) async {
    try {
      final response = await _apiClient.patch(
        ApiConstants.room(id),
        data: {
          if (roomNumber != null) 'room_number': roomNumber.trim(),
          if (buildingName != null) 'building_name': buildingName.trim(),
          if (monthlyRent != null) 'monthly_rent': monthlyRent,
          if (status != null) 'status': status.toUpperCase(),
          if (propertyAddress != null) 'property_address': propertyAddress.trim(),
          if (imageUrl != null) 'image_url': imageUrl.trim(),
        },
      );
      final Map<String, dynamic> roomJson = response is Map<String, dynamic>
          ? (response['room'] is Map<String, dynamic> ? response['room'] as Map<String, dynamic> : response)
          : {};
      return RoomModel.fromJson(roomJson);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to update room: $e');
    }
  }

  /// Deletes a room
  Future<void> deleteRoom(String id) async {
    try {
      await _apiClient.delete(ApiConstants.room(id));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Failed to delete room: $e');
    }
  }
}
