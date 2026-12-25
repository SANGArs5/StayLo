import 'package:flutter/material.dart';
import '../../features/auth/presentation/screens/create_account_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/home/presentation/screens/landlord_dashboard_screen.dart';
import '../../features/home/presentation/screens/landlord_leases_screen.dart';
import '../../features/home/presentation/screens/landlord_maintenance_screen.dart';
import '../../features/home/presentation/screens/renter_dashboard_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';

/// Central route names and routing generator for StayLo.
class AppRoutes {
  AppRoutes._();

  /// Global Navigator key for seamless navigation without BuildContext (e.g. token expiry)
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String signIn = '/sign-in';
  static const String createAccount = '/create-account';
  static const String forgotPassword = '/forgot-password';
  static const String roleSelection = '/role-selection';
  static const String home = '/home';
  static const String renterHome = '/renter-home';
  static const String landlordHome = '/landlord-home';
  static const String landlordRooms = '/landlord-rooms';
  static const String landlordLeases = '/landlord-leases';
  static const String landlordInvoices = '/landlord-invoices';
  static const String landlordPayments = '/landlord-payments';
  static const String landlordMaintenance = '/landlord-maintenance';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );

      case onboarding:
        return MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
          settings: settings,
        );

      case signIn:
        return MaterialPageRoute(
          builder: (_) => const SignInScreen(),
          settings: settings,
        );

      case createAccount:
        return MaterialPageRoute(
          builder: (_) => const CreateAccountScreen(),
          settings: settings,
        );

      case forgotPassword:
        return MaterialPageRoute(
          builder: (_) => const ForgotPasswordScreen(),
          settings: settings,
        );

      case roleSelection:
        return MaterialPageRoute(
          builder: (_) => const RoleSelectionScreen(),
          settings: settings,
        );

      case renterHome:
        return MaterialPageRoute(
          builder: (_) => const RenterDashboardScreen(),
          settings: settings,
        );

      case landlordRooms:
        return MaterialPageRoute(
          builder: (_) => const LandlordDashboardScreen(initialTabIndex: 1),
          settings: settings,
        );

      case landlordLeases:
        return MaterialPageRoute(
          builder: (_) => const LandlordLeasesScreen(),
          settings: settings,
        );

      case landlordInvoices:
      case landlordPayments:
        return MaterialPageRoute(
          builder: (_) => const LandlordDashboardScreen(initialTabIndex: 2),
          settings: settings,
        );

      case landlordMaintenance:
        return MaterialPageRoute(
          builder: (_) => const LandlordMaintenanceScreen(),
          settings: settings,
        );

      case landlordHome:
        return MaterialPageRoute(
          builder: (_) => const LandlordDashboardScreen(),
          settings: settings,
        );

      case home:
        final args = settings.arguments as Map<String, dynamic>?;
        final role = args?['role'] as String?;
        if (role == 'renter') {
          return MaterialPageRoute(
            builder: (_) => const RenterDashboardScreen(),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const LandlordDashboardScreen(),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
          settings: settings,
        );
    }
  }
}
