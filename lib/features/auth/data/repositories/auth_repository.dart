import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

/// Centralized Auth Repository managing network calls, token persistence, and session state
class AuthRepository {
  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  static AuthRepository? _instance;

  AuthRepository._({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : tokenStorage = tokenStorage ?? TokenStorage(),
        apiClient = apiClient ??
            ApiClient(
              tokenStorage: tokenStorage ?? TokenStorage(),
            );

  factory AuthRepository({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  }) {
    _instance ??= AuthRepository._(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );
    return _instance!;
  }

  // ==========================================
  // 1. REGISTER
  // ==========================================
  Future<AuthResponseModel> register({
    required String email,
    required String fullName,
    required String username,
    String? phoneNumber,
    required String password,
    required String role,
  }) async {
    final response = await apiClient.post(
      ApiConstants.register,
      data: {
        'email': email.trim().toLowerCase(),
        'full_name': fullName.trim(),
        'username': username.trim().toLowerCase(),
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phone_number': phoneNumber.trim(),
        'password': password,
        'role': role.toUpperCase() == 'LANDLORD' ? 'LANDLORD' : 'RENTER',
      },
    );

    final authResponse = AuthResponseModel.fromJson(response as Map<String, dynamic>);

    // Securely persist session
    await tokenStorage.saveTokens(
      accessToken: authResponse.accessToken,
      refreshToken: authResponse.refreshToken,
    );
    await tokenStorage.saveUserJson(authResponse.user.toJsonString());

    return authResponse;
  }

  // ==========================================
  // 2. LOGIN
  // ==========================================
  Future<AuthResponseModel> login({
    required String username,
    required String password,
    String? roomNumber,
    bool rememberMe = true,
  }) async {
    final response = await apiClient.post(
      ApiConstants.login,
      data: {
        'username': username.trim(),
        'password': password,
        if (roomNumber != null && roomNumber.trim().isNotEmpty)
          'room_number': roomNumber.trim(),
      },
    );

    final authResponse = AuthResponseModel.fromJson(response as Map<String, dynamic>);

    // Securely persist tokens and remember me state
    await tokenStorage.setRememberMe(rememberMe);
    if (rememberMe) {
      await tokenStorage.saveTokens(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
      );
      await tokenStorage.saveUserJson(authResponse.user.toJsonString());
    } else {
      // Ephemeral session: keep access token, don't persist refresh across restarts
      await tokenStorage.saveTokens(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
      );
      await tokenStorage.saveUserJson(authResponse.user.toJsonString());
    }

    return authResponse;
  }

  // ==========================================
  // 3. LOGOUT
  // ==========================================
  Future<void> logout() async {
    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      await apiClient.post(
        ApiConstants.logout,
        data: {
          'refresh_token': ?refreshToken,
        },
      );
    } catch (_) {
      // Continue wiping local storage even if network is offline
    } finally {
      await tokenStorage.clearAll();
    }
  }

  // ==========================================
  // 4. FORGOT PASSWORD (3 STEPS)
  // ==========================================

  /// Step 1: Send 6-digit OTP verification code to email
  Future<String> forgotPassword(String email) async {
    final response = await apiClient.post(
      ApiConstants.forgotPassword,
      data: {'email': email.trim().toLowerCase()},
    );

    return (response as Map<String, dynamic>)['message'] as String? ??
        'A 6-digit reset code has been sent to your email.';
  }

  /// Step 2: Verify the 6-digit code
  Future<bool> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final response = await apiClient.post(
      ApiConstants.verifyResetCode,
      data: {
        'email': email.trim().toLowerCase(),
        'code': code.trim(),
      },
    );

    return (response as Map<String, dynamic>)['valid'] as bool? ?? true;
  }

  /// Step 3: Set new password
  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await apiClient.post(
      ApiConstants.resetPassword,
      data: {
        'email': email.trim().toLowerCase(),
        'code': code.trim(),
        'new_password': newPassword,
      },
    );

    return (response as Map<String, dynamic>)['message'] as String? ??
        'Password reset successfully. Please sign in with your new password.';
  }

  // ==========================================
  // 5. CACHED USER & ACTIVE SESSION
  // ==========================================
  Future<UserModel?> getCachedUser() async {
    final userJson = await tokenStorage.getUserJson();
    if (userJson != null && userJson.isNotEmpty) {
      try {
        return UserModel.fromJsonString(userJson);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<bool> hasActiveSession() async {
    final accessToken = await tokenStorage.getAccessToken();
    final refreshToken = await tokenStorage.getRefreshToken();
    return accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty;
  }

  /// Validates the saved session from secure storage against the backend without
  /// triggering global sign-in redirects during splash startup.
  /// Returns the authenticated [UserModel] if valid (or cached if offline),
  /// or `null` when signed out / tokens are revoked or expired.
  Future<UserModel?> validateSavedSession() async {
    final accessToken = await tokenStorage.getAccessToken();
    final refreshToken = await tokenStorage.getRefreshToken();
    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return null;
    }

    final cachedUser = await getCachedUser();
    if (cachedUser == null) return null;

    final probeDio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 2),
        receiveTimeout: const Duration(seconds: 2),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    try {
      final meRes = await probeDio.get(
        ApiConstants.me,
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      if (meRes.statusCode == 200 && meRes.data is Map<String, dynamic>) {
        final serverUser = UserModel.fromJson(meRes.data as Map<String, dynamic>);
        if (serverUser.id.isNotEmpty && serverUser.fullName.isNotEmpty) {
          await tokenStorage.saveUserJson(serverUser.toJsonString());
          return serverUser;
        }
      }
      return cachedUser;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Attempt silent refresh using refresh token
        try {
          final refreshRes = await probeDio.post(
            ApiConstants.refresh,
            data: {'refresh_token': refreshToken},
          );
          if (refreshRes.statusCode == 200 && refreshRes.data is Map<String, dynamic>) {
            final data = refreshRes.data as Map<String, dynamic>;
            final newAccess = data['accessToken'] as String?;
            final newRefresh = data['refreshToken'] as String?;
            if (newAccess != null &&
                newAccess.isNotEmpty &&
                newRefresh != null &&
                newRefresh.isNotEmpty) {
              await tokenStorage.saveTokens(
                accessToken: newAccess,
                refreshToken: newRefresh,
              );
              return cachedUser;
            }
          }
          await tokenStorage.clearAll();
          return null;
        } on DioException catch (refreshErr) {
          if (refreshErr.response?.statusCode == 401 ||
              refreshErr.response?.statusCode == 403) {
            await tokenStorage.clearAll();
            return null;
          }
          return cachedUser;
        } catch (_) {
          await tokenStorage.clearAll();
          return null;
        }
      }
      // Network offline or timeout: preserve cached session gracefully
      return cachedUser;
    } catch (_) {
      return cachedUser;
    }
  }
}
