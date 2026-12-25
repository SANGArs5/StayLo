import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

/// Global API constants and dynamic base URL detection
class ApiConstants {
  ApiConstants._();

  /// Default local development port matching the NestJS backend
  static const int port = 3000;

  /// Global route prefix configured in NestJS main.ts
  static const String apiPrefix = '/api/v1';

  /// Dynamically resolves the API base URL based on the runtime platform:
  /// - Android Emulator: 10.0.2.2 maps to the host machine's localhost
  /// - iOS Simulator / Web / Windows / macOS / Linux: localhost
  /// - Production: Configured HTTPS domain
  static String get baseUrl {
    // Check for compile-time environment override (e.g. flutter run --dart-define=API_URL=https://api.staylo.com)
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) {
      return envUrl.endsWith('/')
          ? envUrl.substring(0, envUrl.length - 1)
          : envUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:$port$apiPrefix';
    }

    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:$port$apiPrefix';
      }
      if (Platform.isWindows || Platform.isIOS || Platform.isMacOS || Platform.isLinux) {
        return 'http://localhost:$port$apiPrefix';
      }
    } catch (_) {
      // Platform not supported or web fallback
    }

    return 'http://localhost:$port$apiPrefix';
  }

  // Auth endpoints
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetCode = '/auth/verify-reset-code';
  static const String resetPassword = '/auth/reset-password';
  static const String me = '/auth/me';

  // Upload endpoints
  static const String uploads = '/uploads';
  static String uploadFile(String filename) => '/uploads/$filename';

  // Rooms endpoints
  static const String rooms = '/rooms';
  static String room(String id) => '/rooms/$id';

  // Leases endpoints
  static const String leases = '/leases';
  static const String renterActiveLease = '/leases/my-active';
  static const String rentersLookup = '/leases/renters-lookup';
  static String terminateLease(String id) => '/leases/$id/terminate';

  // Invoices endpoints
  static const String invoices = '/invoices';
  static String invoice(String id) => '/invoices/$id';
  static String invoicePaymentSlips(String id) => '/invoices/$id/payment-slips';
  static String verifyInvoicePayment(String id) => '/invoices/$id/verify-payment';

  // Payments endpoints
  static const String paymentSlips = '/payments/slips';
  static String verifyPaymentSlip(String id) => '/payments/slips/$id/verify';
  static const String paymentsSummary = '/payments/summary';

  // Maintenance endpoints
  static const String maintenance = '/maintenance';
  static String maintenanceTicket(String id) => '/maintenance/$id';
  static String updateMaintenanceStatus(String id) => '/maintenance/$id/status';

  // Dashboard endpoints
  static const String landlordDashboard = '/dashboard/landlord';
  static const String renterDashboard = '/dashboard/renter';

  // System endpoints
  static const String health = '/health';
}
