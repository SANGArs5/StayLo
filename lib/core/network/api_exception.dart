import 'package:dio/dio.dart';

/// Clean user-facing exception parsing backend API error responses
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final dynamic details;

  const ApiException({
    this.statusCode = 400,
    required this.message,
    this.details,
  });

  factory ApiException.fromDioError(DioException error) {
    int code = error.response?.statusCode ?? 500;
    String msg = 'An unexpected error occurred. Please try again.';

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return ApiException(
        statusCode: 408,
        message: 'Connection timed out. Please check your internet connection.',
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return ApiException(
        statusCode: 503,
        message: 'Cannot reach the StayLo server. Ensure the backend is running.',
      );
    }

    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final rawMsg = data['message'];
      if (rawMsg is String) {
        msg = rawMsg;
      } else if (rawMsg is List && rawMsg.isNotEmpty) {
        msg = rawMsg.first.toString();
      }
    }

    return ApiException(
      statusCode: code,
      message: msg,
      details: data,
    );
  }

  @override
  String toString() => message;
}
