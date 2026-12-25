import 'dart:async';
import 'package:dio/dio.dart';
import '../storage/token_storage.dart';
import 'api_constants.dart';

/// Interceptor that attaches JWT Bearer tokens to outgoing requests
/// and seamlessly handles automatic token rotation on 401 Unauthorized
/// with request queuing to prevent race conditions.
class AuthInterceptor extends QueuedInterceptor {
  final TokenStorage tokenStorage;
  final Dio dio;
  final void Function()? onSessionExpired;

  bool _isRefreshing = false;
  final List<Completer<void>> _refreshQueue = [];

  AuthInterceptor({
    required this.tokenStorage,
    required this.dio,
    this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip attaching token for unauthenticated public routes
    final path = options.path;
    final isPublic = path.contains(ApiConstants.login) ||
        path.contains(ApiConstants.register) ||
        path.contains(ApiConstants.forgotPassword) ||
        path.contains(ApiConstants.verifyResetCode) ||
        path.contains(ApiConstants.resetPassword) ||
        path.contains(ApiConstants.refresh);

    if (!isPublic) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Only attempt refresh on 401 Unauthorized and non-refresh routes
    if (err.response?.statusCode != 401 ||
        err.requestOptions.path.contains(ApiConstants.refresh) ||
        err.requestOptions.path.contains(ApiConstants.login)) {
      return handler.next(err);
    }

    // If a refresh is already in flight, queue this request
    if (_isRefreshing) {
      final completer = Completer<void>();
      _refreshQueue.add(completer);

      try {
        await completer.future;
        // Retry the original request with the new access token
        final response = await _retryRequest(err.requestOptions);
        return handler.resolve(response);
      } catch (e) {
        return handler.next(err);
      }
    }

    _isRefreshing = true;

    try {
      final currentRefreshToken = await tokenStorage.getRefreshToken();
      if (currentRefreshToken == null || currentRefreshToken.isEmpty) {
        throw Exception('No refresh token available');
      }

      // Dispatch standalone refresh request bypassing this interceptor to avoid loops
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final refreshResponse = await refreshDio.post(
        ApiConstants.refresh,
        data: {'refresh_token': currentRefreshToken},
      );

      if (refreshResponse.statusCode == 200 && refreshResponse.data != null) {
        final data = refreshResponse.data as Map<String, dynamic>;
        final newAccessToken = data['accessToken'] as String;
        final newRefreshToken = data['refreshToken'] as String;

        await tokenStorage.saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
        );

        // Notify and unblock all queued requests
        for (final completer in _refreshQueue) {
          if (!completer.isCompleted) completer.complete();
        }
        _refreshQueue.clear();

        // Retry the initial failed request with the new token
        final retryResponse = await _retryRequest(err.requestOptions);
        return handler.resolve(retryResponse);
      } else {
        throw Exception('Failed to rotate token');
      }
    } catch (e) {
      // Refresh failed or token was compromised/revoked
      for (final completer in _refreshQueue) {
        if (!completer.isCompleted) completer.completeError(e);
      }
      _refreshQueue.clear();

      await tokenStorage.clearAll();
      onSessionExpired?.call();

      return handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<Response<dynamic>> _retryRequest(RequestOptions requestOptions) async {
    final token = await tokenStorage.getAccessToken();
    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return dio.request(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }
}
