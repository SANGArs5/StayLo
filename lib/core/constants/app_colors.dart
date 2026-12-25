import 'package:flutter/material.dart';

/// Centralized color palette for the StayLo application.
/// Ensures consistent branding, high contrast, and easy theme customization.
class AppColors {
  AppColors._();

  // --- Brand Primary Colors ---
  static const Color primary = Color(0xFF0091CF);
  static const Color primaryLight = Color(0xFF1BA8D5);
  static const Color primaryDark = Color(0xFF015A83);
  static const Color primaryCyan = Color(0xFF00A2D3);

  // Gradient matching the full-screen onboarding
  static const Color primaryGradientStart = Color(0xFF00A2D3);
  static const Color primaryGradientMiddle = Color(0xFF0287BE);
  static const Color primaryGradientEnd = Color(0xFF016692);

  // Auth Header Soft Gradient (Light theme matching Screen 4)
  static const Color authHeaderStart = Color(0xFFD6EFFC);
  static const Color authHeaderEnd = Color(0xFFEDF6FC);

  // --- Secondary & Accent ---
  static const Color accentTeal = Color(0xFF00A2D3);
  static const Color darkSlate = Color(0xFF1E293B);
  static const Color iconGrey = Color(0xFF64748B);
  static const Color successGreen = Color(0xFF10B981);

  // --- Form & Input Elements ---
  static const Color inputBackground = Color(0xFFF5F7FA);
  static const Color inputBorder = Color(0xFFE2E8F0);
  static const Color inputFocusedBorder = Color(0xFF0091CF);
  static const Color placeholderText = Color(0xFF94A3B8);

  // --- Neutrals ---
  static const Color white = Color(0xFFFFFFFF);
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color borderLight = Color(0xFFE2E8F0);

  // --- Glassmorphism & Translucencies ---
  static const Color glassFill = Color(0x28FFFFFF);
  static const Color glassBorder = Color(0x40FFFFFF);
  static const Color glassShadow = Color(0x1A000000);

  // --- Gradients ---
  static const LinearGradient onboardingGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      primaryGradientStart,
      primaryGradientMiddle,
      primaryGradientEnd,
    ],
    stops: [0.0, 0.50, 1.0],
  );

  static const LinearGradient authHeaderGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE0F2FE),
      Color(0xFFF0F9FF),
      Color(0xFFF8FAFC),
    ],
  );

  static const LinearGradient cardGlassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x38FFFFFF),
      Color(0x18FFFFFF),
    ],
  );
}
